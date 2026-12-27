#!/usr/bin/env bash
# Run the same gate locally and on GitHub. Never erase or reuse a developer's device.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate
runtime="$(xcrun simctl list runtimes --json | jq -r '
  [.runtimes[] | select(.isAvailable and (.identifier | contains(".SimRuntime.iOS-")))
   | .parts = (.version | split(".") | map(tonumber)) | select(.parts[0] >= 26)]
  | max_by(.parts).identifier // empty')"
if [[ -z "$runtime" ]]; then
    echo "Install an iOS 26 or later simulator with xcodebuild -downloadPlatform iOS." >&2
    exit 1
fi

mkdir -p build/test-results
results="$(mktemp -d "$PWD/build/test-results/run.XXXXXX")"
echo "Test results in $results"
device="$(xcrun simctl create "Muxi tests $$" com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro-Max "$runtime")"
cleanup() {
    xcrun simctl shutdown "$device" >/dev/null 2>&1 || true
    xcrun simctl delete "$device"
}
trap cleanup EXIT
xcrun simctl bootstatus "$device" -b

bundle="$results/Muxi.xcresult"
test_status=0
# Keep XCTest attachments and logs without collecting a system-wide diagnostic archive.
xcodebuild test -project Muxi.xcodeproj -scheme Muxi \
    -destination "platform=iOS Simulator,id=$device" \
    -resultBundlePath "$bundle" \
    -enableCodeCoverage YES -parallel-testing-enabled NO \
    -collect-test-diagnostics never \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 300 \
    2>&1 | tee "$results/xcodebuild.log" || test_status=$?

# Keep the evidence for failed tests as well as coverage regressions.
if [[ ! -d "$bundle" ]]; then
    echo "Xcode produced no test result bundle." >&2
    exit 1
fi
xcrun xcresulttool get test-results tests --path "$bundle" > "$results/tests.json"
xcrun xccov view --report --json "$bundle" > "$results/coverage.json"
python3 Scripts/verify_tests.py "$results" 2>&1 | tee "$results/summary.txt"
exit "$test_status"

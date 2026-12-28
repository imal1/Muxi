#!/usr/bin/env bash
# Run Muxi's real-device hardware & OS verification suite on a connected iPhone/iPad.
#
# Usage:
#   DEVELOPMENT_TEAM=<TEAM_ID> Scripts/test-device.sh
#   DEVELOPMENT_TEAM=<TEAM_ID> Scripts/test-device.sh --ui
#   DEVELOPMENT_TEAM=<TEAM_ID> Scripts/test-device.sh --all --udid <DEVICE_UDID>
#
# Optional live remote SSH smoke env vars:
#   MUXI_DEVICE_SSH_HOST=192.168.1.10 MUXI_DEVICE_SSH_USER=ubuntu MUXI_DEVICE_SSH_PASSWORD=secret
set -euo pipefail
cd "$(dirname "$0")/.."

UDID=""
RUN_UI=0
RUN_ALL=0
TEAM="${DEVELOPMENT_TEAM:-}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --udid)
            UDID="${2:-}"
            shift 2
            ;;
        --team)
            TEAM="${2:-}"
            shift 2
            ;;
        --ui)
            RUN_UI=1
            shift
            ;;
        --all)
            RUN_ALL=1
            shift
            ;;
        -h|--help)
            sed -n '2,12p' "$0"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

# Auto-detect first connected physical iOS device if --udid was not provided.
if [[ -z "$UDID" ]]; then
    dev_json="$(mktemp)"
    trap 'rm -f "$dev_json"' EXIT
    xcrun devicectl list devices --json-output "$dev_json" >/dev/null 2>&1 || true
    UDID="$(jq -r '
      [.result.devices[]
       | select(.hardwareProperties.reality == "physical"
                and (.hardwareProperties.platform == "iOS")
                and (.connectionProperties.tunnelState == "connected"
                     or .connectionProperties.pairingState == "paired"))
       | {udid: .hardwareProperties.udid,
          name: .deviceProperties.name,
          state: (.connectionProperties.tunnelState // "disconnected")}]
      | sort_by(.state != "connected")
      | .[0].udid // empty
    ' "$dev_json" 2>/dev/null || true)"
fi

if [[ -z "$UDID" ]]; then
    echo "No physical iOS device found. Connect an unlocked iPhone/iPad (iOS 26+) via USB or Wi-Fi and trust this Mac." >&2
    xcrun devicectl list devices >&2 || true
    exit 1
fi

if [[ -z "$TEAM" ]]; then
    # Read the 10-character Apple Team ID from the certificate's Organizational Unit (OU).
    TEAM="$(security find-certificate -c "Apple Development" -p 2>/dev/null \
        | openssl x509 -noout -subject 2>/dev/null \
        | sed -n 's/.*OU=\([A-Z0-9]\{10\}\).*/\1/p' \
        | head -n 1 || true)"
fi

if [[ -z "$TEAM" ]]; then
    echo "DEVELOPMENT_TEAM is required to sign Muxi for a physical iOS device." >&2
    echo "Export DEVELOPMENT_TEAM=<10-char Apple Team ID> or pass --team <TEAM_ID>." >&2
    exit 1
fi

export DEVELOPMENT_TEAM="$TEAM"
xcodegen generate

mkdir -p build/test-results
results="$(mktemp -d "$PWD/build/test-results/device.XXXXXX")"
bundle="$results/MuxiDevice.xcresult"

ONLY_ARGS=()
if [[ "$RUN_ALL" -eq 0 ]]; then
    ONLY_ARGS+=(-only-testing:MuxiTests/RealDeviceTests)
    if [[ "$RUN_UI" -eq 1 ]]; then
        ONLY_ARGS+=(-only-testing:MuxiUITests/RealDeviceSmokeTests)
    fi
fi

echo "== Real Device Test Run =="
echo "Device UDID : $UDID"
echo "Team ID     : $TEAM"
echo "Results     : $results"
if [[ "$RUN_ALL" -eq 1 ]]; then
    echo "Scope       : Full MuxiTests + MuxiUITests"
elif [[ "$RUN_UI" -eq 1 ]]; then
    echo "Scope       : RealDeviceTests + RealDeviceSmokeTests"
else
    echo "Scope       : RealDeviceTests"
fi

test_status=0
xcodebuild test \
    -project Muxi.xcodeproj \
    -scheme Muxi \
    -destination "platform=iOS,id=$UDID" \
    -allowProvisioningUpdates \
    -resultBundlePath "$bundle" \
    -test-timeouts-enabled YES \
    -default-test-execution-time-allowance 180 \
    "${ONLY_ARGS[@]}" \
    2>&1 | tee "$results/xcodebuild.log" || test_status=$?

if [[ -d "$bundle" ]]; then
    xcrun xcresulttool get test-results tests --path "$bundle" > "$results/tests.json" 2>/dev/null || true
    echo "Result bundle: $bundle"
fi

exit "$test_status"

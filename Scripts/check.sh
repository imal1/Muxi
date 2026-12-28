#!/usr/bin/env bash

set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
PROJECT_LOCK_ID="$(printf '%s' "${ROOT_DIR}" | cksum | awk '{print $1}')"
XCODEGEN_LOCK_DIR="${TMPDIR:-/tmp}/muxi-xcodegen-${PROJECT_LOCK_ID}.lock"
TMP_DIR=""
XCODEGEN_LOCK_HELD=0
PASSES=0
SKIPS=0
FAILURES=0
RUN_BENCH=0
RUN_APP_BUILD=0
RUN_SIM_BUILD=0
RUN_SIM_SMOKE=0

for arg in "$@"; do
  case "${arg}" in
    --bench)
      RUN_BENCH=1
      ;;
    --app-build)
      RUN_APP_BUILD=1
      ;;
    --sim-build)
      RUN_SIM_BUILD=1
      ;;
    --sim-smoke)
      RUN_SIM_SMOKE=1
      ;;
    -h|--help)
      printf 'Usage: %s [--bench] [--app-build] [--sim-build] [--sim-smoke]\n' "$0"
      exit 0
      ;;
    *)
      printf 'Unknown argument: %s\n' "${arg}" >&2
      printf 'Usage: %s [--bench] [--app-build] [--sim-build] [--sim-smoke]\n' "$0" >&2
      exit 2
      ;;
  esac
done

cleanup() {
  if [[ "${XCODEGEN_LOCK_HELD}" -eq 1 && -d "${XCODEGEN_LOCK_DIR}" ]]; then
    rmdir "${XCODEGEN_LOCK_DIR}" 2>/dev/null || true
  fi
  if [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

section() {
  printf '\n== %s ==\n' "$1"
}

pass() {
  PASSES=$((PASSES + 1))
  printf 'PASS %s\n' "$1"
}

skip() {
  SKIPS=$((SKIPS + 1))
  printf 'SKIP %s\n' "$1"
}

fail() {
  FAILURES=$((FAILURES + 1))
  printf 'FAIL %s\n' "$1"
}

run_or_fail() {
  local label="$1"
  shift
  if "$@"; then
    pass "${label}"
  else
    fail "${label}"
  fi
}

run_in_root_or_fail() {
  local label="$1"
  shift
  if (cd "${ROOT_DIR}" && "$@"); then
    pass "${label}"
  else
    fail "${label}"
  fi
}

acquire_xcodegen_lock() {
  local waited=0
  while ! mkdir "${XCODEGEN_LOCK_DIR}" 2>/dev/null; do
    waited=$((waited + 1))
    if [[ "${waited}" -ge 120 ]]; then
      return 1
    fi
    sleep 1
  done
  XCODEGEN_LOCK_HELD=1
}

release_xcodegen_lock() {
  if [[ "${XCODEGEN_LOCK_HELD}" -eq 1 ]]; then
    rmdir "${XCODEGEN_LOCK_DIR}" 2>/dev/null || true
    XCODEGEN_LOCK_HELD=0
  fi
}

run_xcodegen_generate() {
  if ! acquire_xcodegen_lock; then
    fail "xcodegen generate timed out waiting for project generation lock"
    return
  fi

  if (cd "${ROOT_DIR}" && xcodegen generate); then
    release_xcodegen_lock
    pass "xcodegen generate"
  else
    release_xcodegen_lock
    fail "xcodegen generate"
  fi
}

run_xcodebuild_list() {
  local output
  local status
  output="$(cd "${ROOT_DIR}" && xcodebuild -list -project Muxi.xcodeproj 2>&1)"
  status=$?
  printf '%s\n' "${output}"
  if [[ "${status}" -eq 0 ]]; then
    pass "xcodebuild project listing"
  elif printf '%s\n' "${output}" | grep -Eq 'required plugin failed to load|DVTPlugInLoading|runFirstLaunch'; then
    skip "xcodebuild project listing skipped because local Xcode failed to load required plug-ins"
  else
    fail "xcodebuild project listing"
  fi
}

is_xcode_platform_unavailable() {
  grep -Eq 'iOS [0-9.]+ is not installed|Unable to find a destination|Found no destinations'
}

run_xcodebuild_destinations() {
  local output
  local status
  output="$(cd "${ROOT_DIR}" && xcodebuild -project Muxi.xcodeproj -scheme Muxi -showdestinations 2>&1)"
  status=$?
  printf '%s\n' "${output}"
  if [[ "${status}" -eq 0 ]] && printf '%s\n' "${output}" | grep -Eq 'platform:iOS(,| )|platform:iOS Simulator'; then
    pass "xcodebuild app destinations available"
  elif printf '%s\n' "${output}" | is_xcode_platform_unavailable; then
    skip "xcodebuild app destinations unavailable; install the iOS platform/runtime in Xcode before deployability can be verified"
  else
    fail "xcodebuild app destinations"
  fi
}

run_xcodebuild_app_build() {
  local output
  local status
  output="$(cd "${ROOT_DIR}" && xcodebuild -project Muxi.xcodeproj -scheme Muxi -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build 2>&1)"
  status=$?
  printf '%s\n' "${output}"
  if [[ "${status}" -eq 0 ]]; then
    pass "xcodebuild app build"
  elif printf '%s\n' "${output}" | is_xcode_platform_unavailable; then
    skip "xcodebuild app build skipped because this Xcode installation has no eligible iOS destination"
  else
    fail "xcodebuild app build"
  fi
}

run_xcodebuild_sim_build() {
  local output
  local status
  output="$(cd "${ROOT_DIR}" && xcodebuild -project Muxi.xcodeproj -scheme Muxi -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build 2>&1)"
  status=$?
  printf '%s\n' "${output}"
  if [[ "${status}" -eq 0 ]]; then
    pass "xcodebuild simulator app build"
  elif printf '%s\n' "${output}" | is_xcode_platform_unavailable; then
    skip "xcodebuild simulator app build skipped because this Xcode installation has no eligible iOS Simulator destination"
  else
    fail "xcodebuild simulator app build"
  fi
}

run_with_timeout() {
  local label="$1"
  local seconds="$2"
  shift 2
  local output_file
  local pid
  local waited
  local status

  output_file="$(mktemp "${TMPDIR:-/tmp}/muxi-timeout.XXXXXX")" || return 1
  ( "$@" ) >"${output_file}" 2>&1 &
  pid=$!

  waited=0
  while kill -0 "${pid}" 2>/dev/null; do
    if [[ "${waited}" -ge "${seconds}" ]]; then
      kill "${pid}" 2>/dev/null || true
      sleep 1
      kill -9 "${pid}" 2>/dev/null || true
      wait "${pid}" 2>/dev/null || true
      printf '%s timed out after %s seconds\n' "${label}" "${seconds}"
      cat "${output_file}"
      rm -f "${output_file}"
      return 124
    fi
    sleep 1
    waited=$((waited + 1))
  done

  wait "${pid}"
  status=$?
  cat "${output_file}"
  rm -f "${output_file}"
  return "${status}"
}

find_simulator_id() {
  local preferred="${MUXI_SIMULATOR_NAME:-iPhone 17}"
  local output
  output="$(xcrun simctl list devices available 2>&1)" || return 1

  printf '%s\n' "${output}" | awk -v name="${preferred}" '
    $0 ~ "^[[:space:]]+" name " \\(" {
      if (match($0, /\([0-9A-Fa-f-]{36}\)/)) {
        print substr($0, RSTART + 1, RLENGTH - 2)
        exit
      }
    }'
}

find_fallback_simulator_id() {
  local output
  output="$(xcrun simctl list devices available 2>&1)" || return 1

  printf '%s\n' "${output}" | awk '
    $0 ~ /^[[:space:]]+iPhone / {
      if (match($0, /\([0-9A-Fa-f-]{36}\)/)) {
        print substr($0, RSTART + 1, RLENGTH - 2)
        exit
      }
    }'
}

is_simulator_booted() {
  local sim_id="$1"
  xcrun simctl list devices available 2>/dev/null | grep -Eq "\\(${sim_id}\\) \\(Booted\\)"
}

run_xcodebuild_sim_smoke() {
  local sim_id
  local derived_data_dir
  local app_path
  local booted_by_smoke=0
  local build_output
  local build_status
  local smoke_failed=0

  if ! command -v xcrun >/dev/null 2>&1; then
    skip "xcodebuild simulator smoke skipped because xcrun is unavailable"
    return
  fi

  sim_id="$(find_simulator_id)"
  if [[ -z "${sim_id}" ]]; then
    sim_id="$(find_fallback_simulator_id)"
  fi
  if [[ -z "${sim_id}" ]]; then
    skip "xcodebuild simulator smoke skipped because no available iPhone simulator was found"
    return
  fi

  derived_data_dir="$(mktemp -d "${TMPDIR:-/tmp}/muxi-sim-smoke-derived-data.XXXXXX")" || {
    fail "xcodebuild simulator smoke could not create a temporary DerivedData directory"
    return
  }
  app_path="${derived_data_dir}/Build/Products/Debug-iphonesimulator/Muxi.app"

  build_output="$(cd "${ROOT_DIR}" && xcodebuild -quiet -project Muxi.xcodeproj -scheme Muxi -destination 'generic/platform=iOS Simulator' -derivedDataPath "${derived_data_dir}" CODE_SIGNING_ALLOWED=NO build 2>&1)"
  build_status=$?
  printf '%s\n' "${build_output}"
  if [[ "${build_status}" -ne 0 ]]; then
    rm -rf "${derived_data_dir}"
    if printf '%s\n' "${build_output}" | is_xcode_platform_unavailable; then
      skip "xcodebuild simulator smoke skipped because this Xcode installation has no eligible iOS Simulator destination"
    else
      fail "xcodebuild simulator smoke build"
    fi
    return
  fi

  if [[ ! -d "${app_path}" ]]; then
    rm -rf "${derived_data_dir}"
    fail "xcodebuild simulator smoke app bundle missing"
    return
  fi

  printf 'Simulator smoke app built at %s\n' "${app_path}"
  printf 'Using simulator %s\n' "${sim_id}"

  if ! is_simulator_booted "${sim_id}"; then
    if run_with_timeout "simctl boot" 60 xcrun simctl boot "${sim_id}"; then
      booted_by_smoke=1
    elif is_simulator_booted "${sim_id}"; then
      booted_by_smoke=0
    else
      rm -rf "${derived_data_dir}"
      fail "xcodebuild simulator smoke boot"
      return
    fi
  fi

  if ! run_with_timeout "simctl bootstatus" 180 xcrun simctl bootstatus "${sim_id}" -b; then
    smoke_failed=1
    fail "xcodebuild simulator smoke bootstatus"
  elif ! run_with_timeout "simctl install" 120 xcrun simctl install "${sim_id}" "${app_path}"; then
    smoke_failed=1
    fail "xcodebuild simulator smoke install"
  elif ! run_with_timeout "simctl launch" 60 xcrun simctl launch --terminate-running-process "${sim_id}" dev.imali.Muxi; then
    smoke_failed=1
    fail "xcodebuild simulator smoke launch"
  elif ! run_with_timeout "simctl terminate" 30 xcrun simctl terminate "${sim_id}" dev.imali.Muxi; then
    smoke_failed=1
    fail "xcodebuild simulator smoke terminate"
  fi

  if [[ "${booted_by_smoke}" -eq 1 ]]; then
    run_with_timeout "simctl shutdown" 60 xcrun simctl shutdown "${sim_id}" || true
  fi

  rm -rf "${derived_data_dir}"

  if [[ "${smoke_failed}" -eq 0 ]]; then
    pass "xcodebuild simulator smoke"
  fi
}

section "Tooling"
if command -v swift >/dev/null 2>&1; then
  swift --version | head -n 1
  pass "swift available"
else
  fail "swift missing"
fi

if command -v jq >/dev/null 2>&1; then
  jq --version
  pass "jq available"
else
  skip "jq missing; resource JSON validation skipped"
fi

if command -v xcodegen >/dev/null 2>&1; then
  xcodegen --version
  pass "xcodegen available"
else
  skip "xcodegen missing; project generation skipped"
fi

if xcodebuild -version >/dev/null 2>&1; then
  xcodebuild -version | head -n 1
  pass "full Xcode available"
else
  skip "full Xcode unavailable; xcodebuild checks skipped"
fi

if xcrun --sdk iphoneos --show-sdk-path >/dev/null 2>&1; then
  pass "iPhoneOS SDK available"
else
  skip "iPhoneOS SDK unavailable; device SDK checks skipped"
fi

section "Resources"
# The asset catalogue and its appiconset are gone: iOS 26 takes the icon from the
# Icon Composer package, and the exported PNG set it replaced was generated from a
# previous version of the icon. The manifest inside the package is what is worth
# validating now.
if command -v jq >/dev/null 2>&1; then
  run_or_fail "app icon manifest is valid" \
    jq empty \
    "${ROOT_DIR}/Muxi/Resources/AppIcon.icon/icon.json"
fi

section "Project"
if command -v xcodegen >/dev/null 2>&1; then
  run_xcodegen_generate
fi

if xcodebuild -version >/dev/null 2>&1; then
  run_xcodebuild_list
  run_xcodebuild_destinations
else
  skip "xcodebuild project listing skipped because full Xcode is unavailable"
  skip "xcodebuild app destination check skipped because full Xcode is unavailable"
fi

section "TerminalCore"
if command -v swiftc >/dev/null 2>&1; then
  GHOSTTY_MACOS_DIR="$(find "${ROOT_DIR}/Benchmarks/CoreBenchmarks/.build/artifacts" "${HOME}/Library/Developer/Xcode/DerivedData" -type d -path "*/ghostty-vt.xcframework/macos-arm64_x86_64" 2>/dev/null | head -n 1)"
  if [[ -z "${GHOSTTY_MACOS_DIR}" ]]; then
    (cd "${ROOT_DIR}" && swift package --package-path Benchmarks/CoreBenchmarks resolve >/dev/null 2>&1 || true)
    GHOSTTY_MACOS_DIR="$(find "${ROOT_DIR}/Benchmarks/CoreBenchmarks/.build/artifacts" "${HOME}/Library/Developer/Xcode/DerivedData" -type d -path "*/ghostty-vt.xcframework/macos-arm64_x86_64" 2>/dev/null | head -n 1)"
  fi
  GHOSTTY_SWIFTC_FLAGS=()
  if [[ -n "${GHOSTTY_MACOS_DIR}" ]]; then
    GHOSTTY_SWIFTC_FLAGS=(-I "${GHOSTTY_MACOS_DIR}/Headers" -L "${GHOSTTY_MACOS_DIR}" -lghostty-vt)
  fi
  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/muxi-core-check.XXXXXX")"
  HARNESS="${TMP_DIR}/main.swift"
  BINARY="${TMP_DIR}/corecheck"
  ENGINE_HARNESS="${TMP_DIR}/main.swift"
  ENGINE_BINARY="${TMP_DIR}/enginecheck"

  cat >"${HARNESS}" <<'SWIFT'
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("corecheck failed: \(message)\n", stderr)
        exit(1)
    }
}

let parser = VTParser()
let buffer = TerminalBuffer(cols: 8, rows: 3)

parser.parse(Array("hello".utf8), into: buffer)
parser.parse([0x1b] + Array("[2;3H".utf8), into: buffer)
parser.parse(Array("中".utf8), into: buffer)
parser.parse([0x1b] + Array("[?2004;1004h".utf8), into: buffer)

let snapshot = buffer.takeDirtySnapshot()
expect(snapshot.cell(row: 0, col: 0).character == "h", "ASCII output should be retained")
expect(snapshot.cell(row: 1, col: 2).character == "中", "UTF-8 output should land at CSI cursor position")
expect(snapshot.cursorCol == 4, "wide character should advance cursor by 2")
expect(snapshot.bracketedPasteEnabled, "bracketed paste mode should be enabled")
expect(snapshot.focusReportingEnabled, "focus reporting mode should be enabled")

let visibleDeltaBuffer = TerminalBuffer(cols: 4, rows: 2)
Array("abcd".utf8).forEach { byte in
    visibleDeltaBuffer.put(Character(UnicodeScalar(byte)))
}
_ = visibleDeltaBuffer.takeDirtySnapshot()
visibleDeltaBuffer.moveCursor(row: 1, col: 2)
visibleDeltaBuffer.put("Z")
let visibleDelta = visibleDeltaBuffer.takeDirtySnapshot(cellMode: .delta, scrollbackMode: .delta)
expect(visibleDelta.cellMode == .delta, "visible delta snapshot should report delta mode")
expect(visibleDelta.dirtyRows == IndexSet(integer: 1), "visible delta snapshot should report dirty visible rows")
expect(visibleDelta.cells.count == visibleDelta.cols, "visible delta snapshot should carry only dirty visible row cells")
expect(visibleDelta.cell(row: 1, col: 2).character == "Z", "visible delta cell lookup should resolve dirty row content")

let scrollback = TerminalBuffer(cols: 4, rows: 2, maxScrollbackRows: 8)
Array("aaaa\r\nbbbb\r\ncccc".utf8).forEach { byte in
    scrollback.put(Character(UnicodeScalar(byte)))
}
let firstDelta = scrollback.takeDirtySnapshot(scrollbackMode: .delta)
expect(firstDelta.scrollbackMode == .delta, "delta snapshot should report delta mode")
expect(firstDelta.scrollbackRows == 1, "first delta snapshot should report total scrollback rows")
expect(firstDelta.scrollbackDroppedRows == 0, "first delta snapshot should not drop rows")
expect(String((0..<firstDelta.cols).map { firstDelta.scrollbackCells[$0].character }) == "aaaa", "first delta snapshot should carry first history row")

Array("\r\ndddd".utf8).forEach { byte in
    scrollback.put(Character(UnicodeScalar(byte)))
}
let secondDelta = scrollback.takeDirtySnapshot(scrollbackMode: .delta)
expect(secondDelta.scrollbackRows == 2, "second delta snapshot should report total scrollback rows")
expect(secondDelta.scrollbackCells.count == 4, "second delta snapshot should only carry one new row")
expect(String((0..<secondDelta.cols).map { secondDelta.scrollbackCells[$0].character }) == "bbbb", "second delta snapshot should carry only newly appended history row")

print("corecheck ok")
SWIFT

  run_or_fail "TerminalCore compiles" \
    swiftc "${GHOSTTY_SWIFTC_FLAGS[@]}" "${ROOT_DIR}"/Muxi/TerminalCore/*.swift "${HARNESS}" -o "${BINARY}"

  if [[ -x "${BINARY}" ]]; then
    run_or_fail "TerminalCore behavior harness" "${BINARY}"
  fi

  cat >"${ENGINE_HARNESS}" <<'SWIFT'
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("enginecheck failed: \(message)\n", stderr)
        exit(1)
    }
}

let engine = TerminalEngine()
let semaphore = DispatchSemaphore(value: 0)
var received: TerminalSnapshot?

engine.resize(cols: 8, rows: 2) { snapshot in
    received = snapshot
    semaphore.signal()
}
expect(semaphore.wait(timeout: .now() + .seconds(2)) == .success, "resize snapshot should arrive")
expect(received?.cols == 8, "resize should update columns")

let feedSemaphore = DispatchSemaphore(value: 0)
engine.feed(Array("ok".utf8)) { snapshot in
    received = snapshot
    feedSemaphore.signal()
}
expect(feedSemaphore.wait(timeout: .now() + .seconds(2)) == .success, "feed snapshot should arrive")
expect(received?.cell(row: 0, col: 0).character == "o", "feed should parse output")

let largeSemaphore = DispatchSemaphore(value: 0)
var largeReceived: TerminalSnapshot?
engine.feed(Array(String(repeating: "x", count: 512).utf8)) { snapshot in
    largeReceived = snapshot
    largeSemaphore.signal()
}
expect(largeSemaphore.wait(timeout: .now() + .seconds(2)) == .success, "large feed snapshot should arrive")
expect(largeReceived?.dirtyRows.isEmpty == false, "large feed snapshot should carry dirty rows")

let coalescingEngine = TerminalEngine()
let coalescingSemaphore = DispatchSemaphore(value: 0)
let coalescingLock = NSLock()
var coalescedSnapshots: [TerminalSnapshot] = []
let recordCoalesced: @Sendable (TerminalSnapshot) -> Void = { snapshot in
    coalescingLock.lock()
    coalescedSnapshots.append(snapshot)
    coalescingLock.unlock()
    coalescingSemaphore.signal()
}

coalescingEngine.feed(Array(String(repeating: "y", count: 512).utf8), deliver: recordCoalesced)
coalescingEngine.feed(Array("z".utf8), deliver: recordCoalesced)
expect(coalescingSemaphore.wait(timeout: .now() + .seconds(2)) == .success, "coalesced feed snapshot should arrive")
Thread.sleep(forTimeInterval: 0.05)
coalescingLock.lock()
let coalescedCount = coalescedSnapshots.count
let coalescedDirtyRowsEmpty = coalescedSnapshots.first?.dirtyRows.isEmpty ?? true
coalescingLock.unlock()
expect(coalescedCount == 1, "stale coalesced render task should not emit an empty follow-up snapshot")
expect(!coalescedDirtyRowsEmpty, "coalesced feed snapshot should retain dirty rows")

print("enginecheck ok")
SWIFT

  run_or_fail "TerminalEngine diagnostics compile" \
    swiftc "${GHOSTTY_SWIFTC_FLAGS[@]}" "${ROOT_DIR}"/Muxi/TerminalCore/*.swift \
      "${ROOT_DIR}"/Muxi/Diagnostics/*.swift \
      "${ROOT_DIR}"/Muxi/Session/TerminalEngine.swift \
      "${ENGINE_HARNESS}" \
      -o "${ENGINE_BINARY}"

  if [[ -x "${ENGINE_BINARY}" ]]; then
    run_or_fail "TerminalEngine diagnostics harness" "${ENGINE_BINARY}"
  fi
else
  fail "swiftc missing"
fi

if [[ "${RUN_BENCH}" -eq 1 ]]; then
  section "Benchmarks"
  if command -v swift >/dev/null 2>&1; then
    run_in_root_or_fail "CoreBenchmarks" swift run -c release --package-path Benchmarks/CoreBenchmarks CoreBenchmarks
  else
    fail "swift missing; benchmark mode cannot run"
  fi
fi

if [[ "${RUN_APP_BUILD}" -eq 1 ]]; then
  section "App Build"
  if xcodebuild -version >/dev/null 2>&1; then
    run_xcodebuild_app_build
  else
    skip "xcodebuild app build skipped because full Xcode is unavailable"
  fi
fi

if [[ "${RUN_SIM_BUILD}" -eq 1 ]]; then
  section "Simulator App Build"
  if xcodebuild -version >/dev/null 2>&1; then
    run_xcodebuild_sim_build
  else
    skip "xcodebuild simulator app build skipped because full Xcode is unavailable"
  fi
fi

if [[ "${RUN_SIM_SMOKE}" -eq 1 ]]; then
  section "Simulator Smoke"
  if xcodebuild -version >/dev/null 2>&1; then
    run_xcodebuild_sim_smoke
  else
    skip "xcodebuild simulator smoke skipped because full Xcode is unavailable"
  fi
fi

section "Summary"
printf 'PASS: %d\n' "${PASSES}"
printf 'SKIP: %d\n' "${SKIPS}"
printf 'FAIL: %d\n' "${FAILURES}"

if [[ "${FAILURES}" -gt 0 ]]; then
  exit 1
fi

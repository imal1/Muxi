#!/usr/bin/env bash
# The end-to-end bench: real editors and a real OpenSSH host driven through
# Muxi's own terminal pipeline, checked against tmux. See docs/E2E-TESTING.md.
#
#   Scripts/e2e.sh                 everything, in the bench container, with coverage
#   Scripts/e2e.sh --filter Vim    only suites matching a regex
#   Scripts/e2e.sh --local         on this machine (needs swift, tmux, vim, nano, less)
#
# In the container an OpenSSH server listens on 127.0.0.1:2222 for the SSH suite.
# Locally the SSH suite skips unless MUXI_E2E_SSH_HOST/PORT/USER/PASSWORD name a
# host — use a throwaway account: the suite writes files under ~/e2e there.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
IMAGE="${MUXI_E2E_IMAGE:-muxi-e2e:latest}"
FILTER=""
LOCAL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --filter) FILTER="$2"; shift 2 ;;
    --local) LOCAL=1; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) printf 'Unknown argument: %s\n' "$1" >&2; exit 2 ;;
  esac
done

# Runs inside the container (or locally): test, then report counts and coverage.
read -r -d '' RUN <<'SCRIPT' || true
set -uo pipefail
cd "${MUXI_E2E_DIR}"
if command -v /usr/sbin/sshd >/dev/null 2>&1 && [ "$(id -u)" = 0 ] && ! pgrep -x sshd >/dev/null; then
  /usr/sbin/sshd
fi
args=(--enable-code-coverage)
[ -n "${MUXI_E2E_FILTER}" ] && args+=(--filter "${MUXI_E2E_FILTER}")
swift test "${args[@]}" 2>&1 | tee .build/e2e.log | grep -E "error:|failed \(|Executed [0-9]+ tests" || true
status=${PIPESTATUS[0]}

echo
echo "== Test cases =="
for suite in $(grep -oE "Test Suite '[A-Za-z]+Tests' started" .build/e2e.log | awk -F"'" '{print $2}' | sort -u); do
  passed=$(grep -cE "Test Case '(-\[[A-Za-z0-9]+\.)?${suite}[ .][^']*' passed" .build/e2e.log || true)
  failed=$(grep -cE "Test Case '(-\[[A-Za-z0-9]+\.)?${suite}[ .][^']*' failed" .build/e2e.log || true)
  skipped=$(grep -cE "Test Case '(-\[[A-Za-z0-9]+\.)?${suite}[ .][^']*' skipped" .build/e2e.log || true)
  printf '%-28s passed %4d  failed %3d  skipped %3d\n' "${suite}" "${passed}" "${failed}" "${skipped}"
done
grep -E "Executed [0-9]+ tests" .build/e2e.log | tail -1

echo
echo "== Line coverage of the app's own sources =="
profdata="$(dirname "$(swift test --show-codecov-path)")/default.profdata"
binary="$(find .build/debug/ -maxdepth 1 -name '*PackageTests.xctest' | head -1)"
if [ -d "${binary}" ]; then binary="${binary}/Contents/MacOS/$(basename "${binary}" .xctest)"; fi
sources=$(find Sources/Muxi -name '*.swift' ! -name 'E2E*' | sort)
llvm_cov="$(command -v llvm-cov || xcrun -f llvm-cov 2>/dev/null || true)"
if [ -n "${llvm_cov}" ] && [ -f "${profdata}" ]; then
  printf '%-28s %8s %8s %8s\n' File Lines Missed Cover
  "${llvm_cov}" report "${binary}" -instr-profile="${profdata}" ${sources} 2>/dev/null \
    | awk '/\.swift / || /^TOTAL/ { n=split($1,p,"/"); printf "%-28s %8s %8s %8s\n", p[n], $(NF-5), $(NF-4), $(NF-3) }'
else
  echo "llvm-cov or profile data unavailable; coverage skipped"
fi
exit "${status}"
SCRIPT

if [[ "${LOCAL}" -eq 1 ]]; then
  MUXI_E2E_DIR="${ROOT_DIR}/E2E" MUXI_E2E_FILTER="${FILTER}" bash -c "${RUN}"
  exit $?
fi

if ! docker image inspect "${IMAGE}" >/dev/null 2>&1; then
  docker build --network host -t "${IMAGE}" "${ROOT_DIR}/E2E/docker"
fi

PROXY_ARGS=()
if [[ -n "${HTTPS_PROXY:-}" ]]; then
  PROXY_ARGS+=(-e "HTTPS_PROXY=${HTTPS_PROXY}" -e "https_proxy=${HTTPS_PROXY}")
fi
if [[ -n "${SSL_CERT_FILE:-}" && -f "${SSL_CERT_FILE}" ]]; then
  PROXY_ARGS+=(-v "${SSL_CERT_FILE}:/etc/e2e-ca.crt:ro" -e GIT_SSL_CAINFO=/etc/e2e-ca.crt -e SSL_CERT_FILE=/etc/e2e-ca.crt)
fi

docker run --rm --network host "${PROXY_ARGS[@]}" \
  -v "${ROOT_DIR}:/muxi" \
  -e MUXI_E2E_DIR=/muxi/E2E -e MUXI_E2E_FILTER="${FILTER}" \
  "${IMAGE}" bash -c "${RUN}"

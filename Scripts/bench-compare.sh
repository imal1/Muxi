#!/usr/bin/env bash
# Compares the terminal core's throughput at a git ref with the working tree.
#
#   Scripts/bench-compare.sh [ref] [runs]      default: origin/main, 7 runs
#
# Both builds use the working tree's benchmark workloads; only the core
# sources (Muxi/TerminalCore) differ. Runs alternate between the two so drift in
# the machine's speed lands on both, and each workload's median is compared.
# Needs swift; Scripts/e2e.sh's Docker image has it:
#
#   docker run --rm -v "$PWD:/muxi" -w /muxi muxi-e2e:latest Scripts/bench-compare.sh 2cfd9c4

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
REF="${1:-origin/main}"
RUNS="${2:-7}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/muxi-bench.XXXXXX")"
trap 'rm -rf "${WORK}"' EXIT

build() {
  local name="$1"
  local dir="${WORK}/${name}"
  mkdir -p "${dir}/Sources/CoreBenchmarks"
  cp "${ROOT_DIR}/Benchmarks/CoreBenchmarks/Package.swift" "${dir}/"
  cp "${ROOT_DIR}/Benchmarks/CoreBenchmarks/Sources/CoreBenchmarks/main.swift" "${dir}/Sources/CoreBenchmarks/"
  for file in TerminalBuffer TerminalCell TerminalModes VTParser; do
    if [[ "${name}" == "before" ]]; then
      git -c safe.directory="*" -C "${ROOT_DIR}" show "${REF}:Muxi/TerminalCore/${file}.swift" > "${dir}/Sources/CoreBenchmarks/${file}.swift"
    else
      cp "${ROOT_DIR}/Muxi/TerminalCore/${file}.swift" "${dir}/Sources/CoreBenchmarks/"
    fi
  done
  swift build -c release --package-path "${dir}" >/dev/null 2>&1 || swift build -c release --package-path "${dir}"
  echo "${dir}/.build/release/CoreBenchmarks"
}

BEFORE="$(build before)"
AFTER="$(build after)"

for run in $(seq 1 "${RUNS}"); do
  "${BEFORE}" | awk -v side=before '/bytes_per_sec|us_per_iteration/ { print side, $0 }' >> "${WORK}/results"
  "${AFTER}" | awk -v side=after '/bytes_per_sec|us_per_iteration/ { print side, $0 }' >> "${WORK}/results"
done

printf 'Core at %s vs the working tree, median of %s alternating runs (lower us/iter is faster)\n\n' "${REF}" "${RUNS}"
printf '%-30s %14s %14s %9s\n' workload "before us/iter" "after us/iter" change
awk '
  {
    side = $1; name = $2
    for (i = 3; i <= NF; i++) if ($i ~ /^us_per_iteration=/) { split($i, kv, "="); value = kv[2] }
    key = name SUBSEP side
    count[key]++; samples[key, count[key]] = value; names[name] = 1
  }
  function median(key,   n, i, j, t, a) {
    n = count[key]
    for (i = 1; i <= n; i++) a[i] = samples[key, i]
    for (i = 1; i <= n; i++) for (j = i + 1; j <= n; j++) if (a[j] < a[i]) { t = a[i]; a[i] = a[j]; a[j] = t }
    return (n % 2) ? a[(n + 1) / 2] : (a[n / 2] + a[n / 2 + 1]) / 2
  }
  END {
    for (name in names) {
      b = median(name SUBSEP "before"); a = median(name SUBSEP "after")
      printf "%-30s %14.3f %14.3f %+8.1f%%\n", name, b, a, (a - b) / b * 100
    }
  }
' "${WORK}/results" | sort

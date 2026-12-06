#!/usr/bin/env bash
# Time the built TypeScript pup's read-only commands: bash scripts/bench-startup.sh [runs] [pup-path]
# Needs `pnpm build` first. Prints median and p95 wall milliseconds per command.
set -euo pipefail

RUNS="${1:-20}"
PUP="${2:-dist/cli/index.js}"
[ -f "$PUP" ] || { echo "bench-startup: $PUP is missing: run pnpm build" >&2; exit 1; }

# python3 supplies the monotonic clock: macOS date has no %N.
time_command() {
  python3 - "$RUNS" "$@" <<'PY'
import subprocess, sys, time
runs = int(sys.argv[1])
cmd = sys.argv[2:]
samples = []
for _ in range(runs):
    start = time.perf_counter()
    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    samples.append((time.perf_counter() - start) * 1000)
samples.sort()
print(f"{samples[len(samples) // 2]:8.0f} {samples[min(len(samples) - 1, int(len(samples) * 0.95))]:8.0f}")
PY
}

echo "node $(node --version), $RUNS runs, wall ms"
printf '%-28s %8s %8s\n' command median p95
printf '%-28s %8s %8s\n' "node -e 0 (floor)" $(time_command node -e 0)
for args in "--version" "--help" "status" "debt" "log"; do
  # shellcheck disable=SC2086
  printf '%-28s %8s %8s\n' "pup $args" $(time_command node "$PUP" $args)
done

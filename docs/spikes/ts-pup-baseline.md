# TypeScript pup baseline (milestone 0 of decision 210)

Measured numbers the Rust targets are set from. Reproduce the startup rows with `pnpm build && bash scripts/bench-startup.sh`.

## Conditions

Node v24.13.1, 20 runs per row (10 for `session recap`), wall milliseconds, 2026-12-06. The machine was busy: load average about 30 on an 8-core Mac, with a build and other sessions running. Treat every figure as an upper bound; the floor row shows the noise (p95 is 1.7x the median for a bare `node -e 0`). Re-run on a quiet machine before fixing a target.

## Startup and hooks

| Command | Median | p95 |
| --- | ---: | ---: |
| `node -e 0` (floor) | 70 | 122 |
| `pup --version` | 1,407 | 2,318 |
| `pup --help` | 1,433 | 3,324 |
| `pup debt` | 1,291 | 1,906 |
| `pup log` | 2,550 | 4,604 |
| `pup status` | 8,661 | 15,124 |
| `pup session recap` (hook that calls pup) | 1,971 | 6,929 |
| `event-log.sh` (`sh` + `jq` append) | 76 | 211 |

Findings:

- `--version` costs 20x the Node floor: the cost is module loading and native `better-sqlite3`, not work.
- The event hook is already cheap (`jq`). Only hooks that call `pup session ...` pay the startup, so decision 210's "each call starts a fresh Node process" holds for those, not for `event-log.sh`.
- `pup status` at 8.7 s is the polling pain: it shells out to git, tmux and `gh`.

## Gate stages and suite

Not re-measured here. Stage times come from decision 95's per-stage `durationMs`; the suite is in `docs/test-suite-timing.md`: 119 files, 4,875 tests, 408 s wall, `land.test.ts` alone 204 s.

## Proposed Rust targets (to confirm on a quiet machine)

| Measure | TS baseline | Target |
| --- | ---: | ---: |
| `pup --version` | 1,407 ms | under 20 ms |
| `pup debt`, `pup log` | 1,291 / 2,550 ms | under 100 ms |
| `pup status` | 8,661 ms | under 500 ms |
| hook calling pup | 1,971 ms | under 30 ms |
| full test suite | 408 s | under 60 s |

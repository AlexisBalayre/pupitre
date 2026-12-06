# 0210. `pup` is rewritten in Rust behind a harness seam (2026-12-06)

- Status: accepted
- Amends: [0078](0078-off-macos-the-gate-refuses-unless-the-operator.md), [0001](0001-sessions-are-interactive-claude-in-tmux-panes.md), [0002](0002-all-session-state-comes-from-hooks-and-transcript.md), [0010](0010-compiled-profile-is-delivered-per-session-via-settings.md), [0019](0019-sessions-do-not-load-repo-local-settings-setting.md)

210. **`pup` is rewritten in Rust behind a harness seam (2026-12-06).**
    The goal is a faster `pup` that drives more than one coding agent. Speed means CLI startup,
    the compiled hooks (each call starts a fresh Node process that opens the store), the test
    suite and gate stages, and the polling of tmux and git. "Provider agnostic" means the coding
    agent varies, not the model: Claude Code and opencode in the first release. The
    PR #457 spike (opencode V2) found that opencode has no hooks, no JSONL transcript and no OS
    sandbox, so the seam cannot be a rename of `src/claude`. About 50 files outside it mention
    Claude and about 20 touch tmux, so the TypeScript boundary leaks.

    **Decisions**
    - **Big-bang.** One Rust `pup` replaces the TypeScript one at a cutover. The code lives in
      a new cargo workspace in this repository, and `src/` is deleted at cutover. Until the
      checkpoint after milestone 3 (below) the operator does not use `pup`: each milestone is a plain Claude Code session in its own
      worktree, merged by PR. The new name, if any, is decided before the first release (the
      `pupitre` and `pup` collisions are still open).
    - **One static binary, no required daemon.** Compiled hooks and CLI calls open the store
      directly. `pup serve` is an optional mode for the dashboard, the watcher and the opencode
      event bridge.
    - **A `Harness` trait and one normalised event stream.** Each harness turns its native
      signals (Claude hooks and JSONL, opencode SSE and its SQLite table) into one event type
      written to the events table. Gates, watchdogs, the dashboard and the TUI read only that
      stream and never branch on the provider. The trait covers launch, steer, interrupt, kill
      and a usage reader. tmux stays the transport for both.
    - **New schema and a one-way importer.** The store gets a provider-neutral `sessions` table
      and a `user_version`. An importer reads the old `~/.pupitre/<project>/` stores. The two
      binaries do not share a store.
    - **opencode runs only in a container.** opencode shell runs with the user's authority, so
      a worker on it runs behind the executor seam of decision 207, through a Docker-compatible
      CLI (Docker or Podman, chosen by config). Claude workers keep the host sandbox. The
      conductor stays Claude-only in the first release.
    - **Platforms.** macOS and Linux, with `sandbox-exec` on macOS and bubblewrap on Linux. This
      amends decision 78, which refuses the gate off macOS unless the operator declares a VM as
      the sandbox. Windows is out. The release workflow ships both binaries.
    - **Stack.** A synchronous core on threads and subprocesses, `rusqlite` (bundled), `ratatui`,
      `clap` and a small HTTP server. One small async runtime is allowed inside the opencode
      adapter only.
    - **Scope.** A full port: the store, sessions, hooks, gate, land, conductor, the loopback
      dashboard and the TUI, the debt adapters, retro, the usage report and the `pup` skill.
      The TypeScript debt adapter shells out to Node and the project's own `tsc` when they are
      present; `pup` itself needs no Node.
    - **Tests.** Port the contract tests for the gate, land, store and hooks. Redesign the
      git-heavy ones with shared fixtures or fakes. Do not port a test that pins only a
      TypeScript internal.
    - **Targets.** Milestone 0 measures the TypeScript `pup` (startup, a hook round trip, each
      gate stage, the suite). The Rust targets are set from those numbers before milestone 1.
      The performance policy of `docs/04-gates-and-debt.md` applies: no complexity without a benchmark.

    **Build order.** 0 benchmarks; 1 store, importer and the event model; 2 the `Harness` trait
    with Claude, and the compiled hooks; 3 gate and land; 4 conductor; 5 dashboard and TUI;
    6 adapters, retro and usage; 7 opencode with its container executor; cutover.

    **Amendments.** 0001 and 0002 hold for the Claude harness only: a harness is an interactive
    agent in a tmux pane whose state arrives as events, and pane contents stay forbidden as a
    state source. 0010 and 0019 become the Claude emitter's rules; the opencode emitter writes
    `opencode.jsonc` and one plugin from the same profile layers and must refuse a repo that
    ships `.opencode/` plugins `pup` did not compile.

    **Checkpoint and models.** After milestones 1 to 3 (store, harness, hooks, gate and land) the
    operator switches to the Rust `pup` for their own tasks, before the conductor and the UI
    land; the cutover stays the end state. Design milestones (the `Harness` trait, the store
    schema, the gate) run on Opus 5.5 and mechanical ports on Sonnet 5.5.

    **What stays open.** The new name. Whether `tool.hook("execute.before")` can block in
    opencode, its server auth header and its local-model tool calls (the spike's first-run
    slice). The cost ceiling for API-key sessions.

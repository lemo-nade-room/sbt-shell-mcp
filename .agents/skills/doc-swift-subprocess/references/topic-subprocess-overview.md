# Swift Subprocess Overview

## Purpose

Provide a practical baseline for launching, observing, and shutting down child
processes from Swift with predictable behavior.

## When to Use

Use this when you need to run external tools (builds, linters, language servers,
shell scripts) and keep your app responsive.

## Key Steps

1. Resolve the executable path first (`/usr/bin/env` for portability, absolute
   path for reproducibility).
2. Choose mode up front: one-shot capture, timeout-bound async, or long-lived
   streaming.
3. Configure stdout/stderr pipes before launch and drain both concurrently.
4. Track state transitions (`starting`, `running`, `terminating`, `exited`) with
   timestamps.
5. Use two-phase teardown (`SIGTERM` then `SIGKILL`) when the process does not
   exit.
6. Always finish with a final `wait` to reap the child.

## Commands or Patterns

- Preflight checks:
  - `command -v swift`
  - `command -v tmux`
- Portable launch shape:
  - `["/usr/bin/env", "swift", "--version"]`
- Deterministic launch shape:
  - `["/usr/bin/swift", "test", "--parallel"]`
- Minimal lifecycle pseudocode:
  - `start()`
  - `readStdoutAndStderrConcurrently()`
  - `wait(timeout: 30)`
  - `if timedOut { sendSignal(SIGTERM); wait(timeout: 2); sendSignal(SIGKILL) }`
  - `wait()` for final status
- Environment baseline:
  - Start from a small explicit map (for example: `PATH`, `HOME`, `LANG`).
  - Add only tool-specific variables required for this command.

## Failure Modes

- Launch succeeds locally but fails in CI because executable discovery differs.
- Child appears hung because stderr is not drained while stdout is drained.
- Cancellation returns but process remains alive due to missing teardown
  escalation.
- Exit result is lost because the parent path throws before final `wait`.

## Source Anchors

- Swift Foundation `Process`, `Pipe`, and `FileHandle` APIs.
- POSIX lifecycle model: spawn, signal, wait, reap.

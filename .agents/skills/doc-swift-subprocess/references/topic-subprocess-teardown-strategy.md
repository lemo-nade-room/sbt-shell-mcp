# Teardown Strategy

## Purpose

Provide a deterministic shutdown flow that leaves no orphan or zombie processes.

## When to Use

Use this in every code path: normal completion, timeout, cancellation, and app
shutdown.

## Key Steps

1. Mark process as terminating to block new writes.
2. Close stdin and stop issuing work.
3. Send graceful termination signal.
4. Wait bounded grace period.
5. Escalate to force kill if needed.
6. Reap child with final `wait` and release resources.

## Commands or Patterns

- Canonical teardown function:
  - `closeStdin()`
  - `send(SIGTERM)`
  - `wait(timeout: graceSeconds)`
  - `if stillRunning { send(SIGKILL) }`
  - `wait()`
- Group-aware teardown:
  - If child spawns helpers, terminate process group first, then child if
    needed.
- App lifecycle hook:
  - Trigger teardown on parent SIGINT/SIGTERM and on host shutdown hooks.
- Shell verification:
  - `ps -o pid,ppid,pgid,stat,command -p <pid>`
  - `pgrep -P <pid>`

## Failure Modes

- Sending terminate/kill and returning before final reap.
- Forgetting to close stdin for tools that wait for EOF.
- Double-terminate races causing misleading logs.
- Teardown code path exits early on timeout exception.

## Source Anchors

- POSIX signal semantics and process reaping.
- Foundation Process termination APIs.

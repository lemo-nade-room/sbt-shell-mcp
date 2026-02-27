# Timeout and Cancellation

## Purpose

Define a cancellation policy that prevents hangs and returns clear timeout
outcomes.

## When to Use

Use this for commands that may stall (network tools, compilers, package
managers, interactive CLIs).

## Key Steps

1. Set explicit timeout budgets per command type.
2. Run child execution under a cancellable task.
3. On timeout, send a soft signal first and record timeout start timestamp.
4. Wait a short grace window.
5. Escalate to force kill.
6. Always drain output and `wait` for final status.

## Commands or Patterns

- Escalation sequence:
  - `sendSignal(SIGTERM)`
  - `wait(grace: 2s)`
  - `sendSignal(SIGKILL)`
  - `wait()`
- Cancellation coupling:
  - Map Swift `Task.cancel()` to the same teardown path used by timeout.
- Result shape:
  - Return structured status: `completed`, `timedOut`, `cancelled`,
    `failed(exitCode)`.
- Budget examples:
  - Lint/format: `10s`
  - Build/test: `120s`
  - Network-heavy tool: `300s` with heartbeat logging

## Failure Modes

- Timeout without kill: child keeps running in background.
- Kill without wait: zombie entry remains.
- Race between natural exit and timeout signal causes wrong terminal state.
- Losing stderr details when cancellation interrupts stream handling.

## Source Anchors

- Swift structured concurrency cancellation model.
- POSIX signal-based timeout handling.

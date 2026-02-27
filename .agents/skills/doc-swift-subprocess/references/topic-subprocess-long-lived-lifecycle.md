# Long Lived Process Lifecycle

## Purpose

Document lifecycle control for subprocesses that stay alive across multiple
requests.

## When to Use

Use this for file watchers, language servers, background build workers, and
tmux-backed sessions.

## Key Steps

1. Start process with health-check handshake.
2. Publish state transitions and PID metadata.
3. Attach continuous stdout/stderr consumers.
4. Detect unexpected exits and choose restart/backoff policy.
5. Stop with graceful then forceful teardown.
6. Confirm terminal state with final `wait`.

## Commands or Patterns

- Startup handshake:
  - Wait for a concrete readiness marker (for example: `Server started`).
- Restart policy:
  - Exponential backoff (`1s`, `2s`, `4s`, `8s`) with max retries.
  - Circuit-break after repeated failures within a short window.
- Stop sequence:
  - `signal(SIGTERM)` -> grace timer -> `signal(SIGKILL)` -> `wait()`.
- Liveness checks:
  - Poll child status and `lastOutputAt`; treat stale output as degraded state.
- Runtime inspection:
  - `ps -o pid,ppid,pgid,etime,stat,command -p <pid>`
  - `kill -0 <pid>` (existence check)

## Failure Modes

- Restart storms due to immediate crash loops.
- Ghost process after host app restart without cleanup hook.
- Reader tasks leaking after child exit.
- Treating "spawned" as "ready" and accepting traffic too early.

## Source Anchors

- Supervisor patterns for long-running child processes.
- POSIX lifecycle and signal escalation model.

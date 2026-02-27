# sbt tmux Integration Pattern

## Purpose

Show a robust pattern for controlling long-running `sbt` work through `tmux`
from Swift.

## When to Use

Use this when builds/tests must survive client reconnects and you need
observable, controllable background sessions.

## Key Steps

1. Create a uniquely named tmux session per workspace/job.
2. Launch `sbt` inside that session with explicit working directory.
3. Send commands via `tmux send-keys` and capture pane output.
4. Parse output markers to determine command completion.
5. Teardown session on completion or timeout.

## Commands or Patterns

- Session lifecycle:
  - `tmux new-session -d -s <name> -c <workspace> 'sbt'`
  - `tmux send-keys -t <name> '<command>' C-m`
  - `tmux capture-pane -pt <name> -S -200`
  - `tmux has-session -t <name>`
  - `tmux kill-session -t <name>`
- Completion marker pattern:
  - Send command + sentinel:
  - `tmux send-keys -t <name> 'test; echo __CODEX_DONE__$?' C-m`
  - Wait until `__CODEX_DONE__` appears in captured pane output.
- Recovery pattern:
  - If controlling process dies, reconnect using session name and resume
    observation.
- Session naming pattern:
  - `<repo>-<job>-<timestamp>` to avoid collisions in parallel CI jobs.

## Failure Modes

- Session name collisions across parallel jobs.
- Parsing raw pane output without stable sentinel markers.
- Orphan tmux sessions accumulating after cancellation.
- Assuming prompt state without clearing prior pane history.

## Source Anchors

- tmux session and pane control commands.
- sbt interactive command execution behavior in persistent shells.

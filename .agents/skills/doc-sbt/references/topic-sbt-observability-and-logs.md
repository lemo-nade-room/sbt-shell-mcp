# Observability and Logs

## Purpose

- Make persistent sbt behavior observable through tmux pane capture and log
  snapshots.
- Define what to inspect for success, failure, and stall diagnosis.
- Standardize evidence collection for troubleshooting and handoff.

## When to Use

- Use whenever a dispatched command appears slow, stuck, or inconsistent.
- Use before killing sessions so root cause evidence is preserved.
- Use when reporting issues to teammates with reproducible log excerpts.

## Key Steps

- Capture recent pane output after every significant command batch.
- Tag captures with timestamp and command context in local log files.
- Track three signals: current task, last success marker, last error marker.
- Keep a short command to collect health evidence in under 10 seconds.

## Commands or Patterns

- Setup:
  - `SESSION=sbt-main; LOGDIR=.tmp/sbt-logs`
- Quick health snapshot:
  - `tmux list-panes -t "$SESSION" -F '#{pane_current_command} #{pane_pid}'`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 120`
- Persist snapshot:
  - `mkdir -p "$LOGDIR"`
  - `tmux capture-pane -t "$SESSION" -p > "$LOGDIR/sbt-$(date +%Y%m%d-%H%M%S).log"`
- Signal checks:
  - `rg '\[success\]' "$LOGDIR"/*.log | tail -n 5`
  - `rg '\[error\]|Exception' "$LOGDIR"/*.log | tail -n 20`
- Dispatch and observe:
  - `tmux send-keys -t "$SESSION" 'test' C-m`
  - `watch -n 2 "tmux capture-pane -t $SESSION -p | tail -n 40"`

## Failure Modes

- Operators inspect only current terminal, not the owning tmux pane.
- Logs are captured without timestamps, making sequence reconstruction hard.
- Output is truncated too aggressively, hiding the first stack trace cause.
- Session is killed before logs are persisted for postmortem.

## Source Anchors

- /workspace/.tmp/sbt/main-command/src/main/scala/sbt/internal/client/NetworkClient.scala
- /workspace/.tmp/sbt/server.md

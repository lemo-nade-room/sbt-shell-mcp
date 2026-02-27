# Recovery Playbook for Persistent Runtime

## Purpose

- Provide a fast, deterministic recovery procedure when the persistent sbt
  runtime degrades.
- Minimize lost time by distinguishing soft recovery from full reset.
- Ensure recovery includes verification checks, not only restart actions.

## When to Use

- Use when commands stop producing output or remain pending unusually long.
- Use when pane process is no longer sbt/java or repeated protocol errors
  appear.
- Use after abrupt machine sleep/resume or network-dependent resolution
  failures.

## Key Steps

- Collect last-known-good evidence from tmux pane before any restart.
- Attempt soft recovery first (`cancel`, `reload`, lightweight compile).
- If soft recovery fails, kill and recreate only the contract session.
- Run post-recovery smoke checks (`compile` and one focused test).

## Commands or Patterns

- Setup:
  - `SESSION=sbt-main; WORKDIR=$PWD; LOGDIR=.tmp/sbt-logs`
- Evidence capture:
  - `mkdir -p "$LOGDIR"`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 200 \
    > "$LOGDIR/recovery-pre-$(date +%s).log"`
- Soft recovery:
  - `tmux send-keys -t "$SESSION" C-c`
  - `tmux send-keys -t "$SESSION" 'reload; compile' C-m`
- Hard recovery:
  - `tmux kill-session -t "$SESSION"`
  - `tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
  - `tmux send-keys -t "$SESSION" \
    'update; compile; testOnly com.example.SmokeSpec' C-m`
- Recovery checks:
  - `tmux has-session -t "$SESSION"`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 120 | rg '\[success\]|\[error\]'`

## Failure Modes

- Restarting immediately without log capture removes root-cause clues.
- Reusing an old broken session name alias points commands to dead pane.
- Hard reset is used for every issue, hiding systematic soft-failure patterns.
- Post-recovery validation is skipped, so regression surfaces later.

## Source Anchors

- /workspace/.tmp/sbt/server.md
- /workspace/.tmp/sbt/protocol/src/main/scala/sbt/protocol/ClientSocket.scala

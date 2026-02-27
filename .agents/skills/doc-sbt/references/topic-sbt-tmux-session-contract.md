# tmux Session Contract for sbt

## Purpose

- Document a strict contract for naming, lifecycle, and ownership of sbt
  sessions.
- Make human and automated clients interoperable against one known target.
- Reduce recovery time by defining exactly how to start, check, and stop
  sessions.

## When to Use

- Use before integrating CI-like local scripts, editor actions, or MCP adapters.
- Use when multiple engineers share operational docs for the same repository.
- Use when session drift has caused flaky command dispatch.

## Key Steps

- Define contract fields: `SESSION`, `WORKDIR`, startup command, and log
  location.
- Enforce one startup path (`ensure-session` script or one command block).
- Require pre-dispatch checks (`has-session`, pane command, recent output).
- Require shutdown rule that only targets the contract session.

## Commands or Patterns

- Contract start:
  - `SESSION=sbt-main; WORKDIR=$PWD`
  - `tmux has-session -t "$SESSION" 2>/dev/null || \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
- Contract validation:
  - `tmux has-session -t "$SESSION"`
  - `tmux list-panes -t "$SESSION" -F '#{pane_current_command}' | rg -x 'sbt|java'`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 60 | rg '\[success\]|\[error\]|sbt:'`
- Contract dispatch:
  - `tmux send-keys -t "$SESSION" 'project core; test' C-m`
- Contract stop:
  - `tmux kill-session -t "$SESSION"`

## Failure Modes

- Session name is hardcoded differently across scripts and docs.
- Missing preflight check sends commands to a non-sbt pane.
- Startup command omits repository `cd`, so sbt loads the wrong build.
- Shared machines accumulate forgotten sessions, causing command cross-talk.

## Source Anchors

- /workspace/.tmp/sbt/README.md
- /workspace/.tmp/sbt/server.md

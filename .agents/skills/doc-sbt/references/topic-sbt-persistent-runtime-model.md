# Persistent Runtime Model with tmux

## Purpose

- Define the operating model where `tmux` owns one persistent `sbt` runtime.
- Separate process ownership (tmux) from command producers (human/tools).
- Provide checks that prove the runtime is active and responsive.

## When to Use

- Use when local tooling must issue many sbt commands per hour.
- Use when you need resilience across terminal disconnects.
- Use when troubleshooting requires a stable process history in one pane.

## Key Steps

- Establish one canonical session name per repository (for example `sbt-main`).
- Start sbt once in that session; avoid ad-hoc shell startups.
- Route every command through one dispatch path (`tmux send-keys`).
- Validate process, prompt, and result markers before each next command.

## Commands or Patterns

- Model bootstrap:
  - `SESSION=sbt-main; WORKDIR=$PWD`
  - `tmux has-session -t "$SESSION" 2>/dev/null || \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
  - `tmux set-option -t "$SESSION" remain-on-exit on`
- Process check:
  - `tmux list-panes -t "$SESSION" \
    -F '#{pane_pid} #{pane_current_command}' | rg ' (sbt|java)$'`
- Deterministic dispatch:
  - `tmux send-keys -t "$SESSION" 'clean; compile; test:compile' C-m`
- Progress check:
  - `tmux capture-pane -t "$SESSION" -p | tail -n 120 | rg '\[success\]|\[error\]'`
- Manual inspection:
  - `tmux attach -t "$SESSION"`

## Failure Modes

- Multiple sessions per repo split caches and invalidate warm runtime benefits.
- Commands are sent before prompt readiness and are effectively lost.
- Pane process changes from sbt to shell after crash and remains unnoticed.
- Session is recreated without cleanup, leaving stale automation references.

## Source Anchors

- /workspace/.tmp/sbt/main/src/main/scala/sbt/internal/CommandExchange.scala
- /workspace/.tmp/sbt/main-command/src/main/scala/sbt/internal/client/NetworkClient.scala

# Why Persistent sbt Runtime

## Purpose

- Explain why one long-lived `sbt` process improves local feedback loops.
- Define practical goals for teams using `tmux` as the runtime owner.
- Set measurable checks for startup, command latency, and stability.

## When to Use

- Use when repeated `sbt` startup cost slows `test`, `compile`, or `run` cycles.
- Use when multiple tools (editor, CLI, scripts) must share one warm JVM.
- Use when you want predictable behavior across shell restarts.

## Key Steps

- Baseline one cold run and one warm run for the same task.
- Start one dedicated `tmux` session and keep it for the workday.
- Send commands to that live process instead of spawning new `sbt` processes.
- Track simple goals: warm attach < 10s, stable task latency, zero stale
  sessions.

## Commands or Patterns

- Define local contract once:
  - `SESSION=sbt-main`
  - `WORKDIR=$PWD`
- Baseline cold vs warm:
  - `time sbt --batch compile`
  - `tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
  - `tmux send-keys -t "$SESSION" 'compile' C-m`
- Health and liveness:
  - `tmux has-session -t "$SESSION"`
  - `tmux list-panes -t "$SESSION" -F '#{pane_current_command} #{pane_pid}'`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 80 | rg '\[success\]|\[error\]|sbt:'`

## Failure Modes

- Team still runs `sbt <task>` directly, creating accidental cold processes.
- Session names are inconsistent, so automation targets the wrong runtime.
- Success criteria are not explicit, so failures are discovered too late.
- `tmux` session exists but sbt process died inside pane.

## Source Anchors

- /workspace/.tmp/sbt/server.md
- /workspace/.tmp/sbt/README.md

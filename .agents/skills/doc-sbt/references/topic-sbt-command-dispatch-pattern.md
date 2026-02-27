# Command Dispatch Pattern

## Purpose

- Standardize how commands are delivered to the persistent sbt runtime.
- Keep dispatch idempotent, observable, and easy to script.
- Avoid race conditions between prompt readiness and command injection.

## When to Use

- Use when building wrappers around `tmux send-keys`.
- Use when chaining multiple sbt commands in one interaction.
- Use when you need predictable command/result boundaries in logs.

## Key Steps

- Preflight: verify session exists and pane command is `sbt` or `java`.
- Dispatch one logical batch using semicolon-separated sbt commands.
- Capture pane output immediately after dispatch for result parsing.
- Apply success/failure checks before sending next batch.

## Commands or Patterns

- Setup once:
  - `SESSION=sbt-main`
- Preflight:
  - `tmux has-session -t "$SESSION"`
  - `tmux list-panes -t "$SESSION" -F '#{pane_current_command}' | rg -x 'sbt|java'`
- Dispatch:
  - `tmux send-keys -t "$SESSION" \
    'reload; compile; testOnly com.example.UnitSpec' C-m`
- Capture:
  - `tmux capture-pane -t "$SESSION" -p | tail -n 200`
- Parser checks:
  - Success: `rg '\[success\]'` appears after the final task output.
  - Failure: `rg '\[error\]|Exception'` appears at any point in the captured
    window.
- Timeout guard example:
  - `timeout 300s bash -lc 'SESSION=sbt-main; until \
    tmux capture-pane -t "$SESSION" -p | tail -n 80 | \
    rg -q "\\[success\\]|\\[error\\]"; do sleep 2; done'`

## Failure Modes

- Sending commands too quickly creates interleaved output and false status
  checks.
- Dispatching raw shell commands into sbt prompt causes parse errors.
- Long-running tasks are misread as hangs without explicit timeout policy.
- Result checks read stale pane content because the capture window is too short.

## Source Anchors

- /workspace/.tmp/sbt/main/src/main/scala/sbt/internal/server/LanguageServerProtocol.scala
- /workspace/.tmp/sbt/protocol/src/main/contraband/server.contra

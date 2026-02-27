# Interactive vs Batch Execution

## Purpose

- Clarify when to use persistent interactive sbt versus one-shot batch
  invocations.
- Optimize for fast feedback while preserving reproducibility in scripted paths.
- Provide command rules so teams do not mix incompatible modes unintentionally.

## When to Use

- Use interactive mode for rapid local iteration (`compile`, `testQuick`,
  `run`).
- Use batch mode for isolated checks, CI parity, or clean environment
  validation.
- Use this guidance when performance issues suggest mode confusion.

## Key Steps

- Default local development to one interactive session in `tmux`.
- Reserve batch commands for explicit cold-start verification points.
- Compare timings between modes with the same task and same branch.
- Document which tasks must run in both modes before merge.

## Commands or Patterns

- Shared setup:
  - `SESSION=sbt-main; WORKDIR=$PWD`
- Interactive startup:
  - `tmux has-session -t "$SESSION" 2>/dev/null || \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
- Interactive execution:
  - `tmux send-keys -t "$SESSION" 'testQuick' C-m`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 80 | rg '\[success\]|\[error\]'`
- Batch baseline:
  - `time sbt --batch clean test`
- Mode comparison:
  - `tmux send-keys -t "$SESSION" 'compile' C-m`
  - `time sbt --batch compile`
- Rule of thumb:
  - Interactive for loops under 5 minutes.
  - Batch for release-like validation and script determinism.

## Failure Modes

- Developers use batch for every task, losing warm-cache advantages.
- Teams trust only interactive results and miss clean-room failures.
- Scripts call interactive session in CI contexts where `tmux` is unavailable.
- Timing comparisons are anecdotal because no baseline commands are recorded.

## Source Anchors

- /workspace/.tmp/sbt/sbt
- /workspace/.tmp/sbt/main-command/src/main/scala/sbt/internal/client/NetworkClient.scala

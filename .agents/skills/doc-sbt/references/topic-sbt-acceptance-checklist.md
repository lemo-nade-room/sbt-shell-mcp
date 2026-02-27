# Acceptance Checklist for Fast Feedback

## Purpose

- Define objective acceptance criteria for a practical tmux + sbt workflow.
- Ensure teams can verify fast feedback claims with repeatable checks.
- Provide a short go/no-go gate before broader rollout.

## When to Use

- Use after initial setup of persistent sbt runtime automation.
- Use after major build changes, plugin updates, or toolchain upgrades.
- Use during onboarding to confirm local environment readiness.

## Key Steps

- Validate runtime contract: one session, correct workdir, alive sbt process.
- Validate command loop: dispatch, observe, parse success/failure markers.
- Validate speed: compare warm loop against cold batch baseline.
- Validate recovery: intentionally restart session and confirm smoke checks
  pass.

## Commands or Patterns

- Setup:
  - `SESSION=sbt-main; WORKDIR=$PWD`
- Contract checks:
  - `tmux has-session -t "$SESSION"`
  - `tmux list-panes -t "$SESSION" \
    -F '#{pane_current_command} #{pane_start_command}' | rg 'sbt|java'`
- Feedback loop checks:
  - `tmux send-keys -t "$SESSION" 'compile; testQuick' C-m`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 160 | rg '\[success\]|\[error\]'`
- Performance check:
  - `tmux send-keys -t "$SESSION" 'compile; compile' C-m`
  - `time sbt --batch compile`
- Recovery check:
  - `tmux kill-session -t "$SESSION" && \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
  - `tmux send-keys -t "$SESSION" 'compile; testOnly com.example.SmokeSpec' C-m`

## Failure Modes

- Checklist passes without any concrete timing or output evidence retained.
- Only happy-path tasks are tested; no restart or failure-path validation.
- Acceptance run uses different session naming than daily workflow.
- Success is inferred from no errors, not from explicit success markers.

## Source Anchors

- /workspace/.tmp/sbt/README.md
- /workspace/.tmp/sbt/server.md

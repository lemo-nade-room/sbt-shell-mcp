# Troubleshooting Swift Subprocess

## Purpose

Provide a practical checklist for diagnosing hung, silent, or flaky subprocess
behavior.

## When to Use

Use this when subprocess execution differs between local dev, CI, and
production.

## Key Steps

1. Log full launch context: executable, args, cwd, env diff.
2. Verify executable resolution and permissions.
3. Confirm both stdout and stderr are actively drained.
4. Reproduce with the same env and working directory outside the app.
5. Inspect timeout/kill path and final wait behavior.
6. Add targeted probes (timestamps around start, signal, wait, exit).

## Commands or Patterns

- Diagnostics to run externally:
  - `command -v <tool>`
  - `ls -l "$(command -v <tool>)"`
  - `env | sort`
  - `pwd`
  - `cd <same-cwd> && env -i PATH="$PATH" HOME="$HOME" <exact command>`
- Logging pattern:
  - Emit `pid`, `cwd`, env diff keys, start time, signal sent, wait duration,
    final exit status.
- Hang triage:
  - If no output and no exit, confirm stdin is closed and both stream readers
    are still alive.
- Linux process checks:
  - `ps -o pid,ppid,pgid,stat,command -p <pid>`
  - `cat /proc/<pid>/status | sed -n '1,20p'`

## Failure Modes

- PATH mismatch between interactive shell and app runtime.
- Buffered output assumptions hiding logs until process exit.
- CI-only failures from missing dependencies or permissions.
- Missing launch context in logs, making failures non-reproducible.

## Source Anchors

- Standard Unix diagnostics for process launch and environment inspection.
- Swift subprocess logging and timeout instrumentation patterns.

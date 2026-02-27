# Event and Job Selection

## Purpose

- Run only the workflow scope you need during local verification.
- Reduce run time by selecting event, job, and workflow path explicitly.
- Make failures attributable to one target, not mixed workflow output.

## When to Use

- Use when multiple workflows exist under `.github/workflows/`.
- Use when only one job (`format`, `lint`, etc.) needs rerun.
- Use when custom event payload is required for reproduction.

## Key Steps

- Discover runnable jobs first (`--list`).
- Run by event name for broad verification (`push`, `pull_request`).
- Run by job ID (`-j`) for fast focused loops.
- Restrict workflow scope with `-W` and optional `--no-recurse`.

## Commands or Patterns

- `act --list`
- `act push`
- `act pull_request`
- `act -W .github/workflows/ci-markdown.yaml -j format`
- `act -W .github/workflows/ci-markdown.yaml -j lint`
- `act -e .github/act/pull_request.json pull_request`

## Failure Modes

- Job ID typo causes "no stages to run" confusion.
- Running without `-W` in large repos executes unintended workflows.
- Event payload path mismatch hides event-dependent bugs.

## Source Anchors

- /workspace/.tmp/act/cmd/root.go
- /workspace/.tmp/act/cmd/list.go

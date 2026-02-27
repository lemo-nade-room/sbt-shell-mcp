# act Overview and Goals

## Purpose

- Explain what `act` provides for local GitHub Actions execution.
- Establish a fast local feedback loop before pushing workflow changes.
- Clarify that `act` relies on Docker-backed runner containers.

## When to Use

- Use when editing `.github/workflows/*.yml` and you need quick feedback.
- Use when validating one workflow or one job without a push cycle.
- Use when you need local reproduction of CI behavior.

## Key Steps

- Confirm Docker daemon health first.
- List available workflows/jobs, then narrow scope.
- Run targeted jobs before running full event flows.
- Keep image mapping explicit to avoid environment drift.

## Commands or Patterns

- `docker info >/dev/null`
- `act --list`
- `act -W .github/workflows/ci-markdown.yaml`
- `act push`
- `act pull_request`

## Failure Modes

- Running without Docker and misreading errors as YAML issues.
- Executing full workflows by default and slowing iteration.
- Assuming local default image exactly matches GitHub-hosted runners.

## Source Anchors

- /workspace/.tmp/act/README.md
- /workspace/.tmp/act/cmd/root.go

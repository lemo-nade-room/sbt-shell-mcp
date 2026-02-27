# Validation and Dry-run

## Purpose

- Catch workflow syntax/schema issues before full execution.
- Shorten feedback loops when container execution is unnecessary.
- Separate planning failures from runtime/toolchain failures.

## When to Use

- Use before first local full run of a new workflow file.
- Use when Docker is unavailable but workflow checks are needed.
- Use when changing matrices or conditional job definitions.

## Key Steps

- Run `--validate` (and `--strict` when needed) for schema checks.
- Run `--dryrun` to build execution plan without container creation.
- Use `--graph` and `--list` to confirm expected stage/job layout.
- Move to real run after plan and validation are clean.

## Commands or Patterns

- `act --validate -W .github/workflows/ci-markdown.yaml`
- `act --validate --strict`
- `act --dryrun push`
- `act --list`
- `act --graph`

## Failure Modes

- Assuming dry-run catches runtime dependency failures.
- Skipping validate and debugging syntax errors as runtime issues.
- Reading list/graph output without matching event filter.

## Source Anchors

- /workspace/.tmp/act/cmd/root.go
- /workspace/.tmp/act/pkg/model/planner.go

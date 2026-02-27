# Debug Loop and Troubleshooting

## Purpose

- Provide a deterministic loop for diagnosing local workflow failures.
- Improve observability with focused logging options.
- Resolve common "no stages" and runner mismatch failures quickly.

## When to Use

- Use when `act` exits early with planning or target-selection errors.
- Use when behavior differs between local `act` and GitHub Actions.
- Use when parallel jobs make plain logs hard to parse.

## Key Steps

- Start with `--list` and `-j` to verify target identifiers.
- Increase log detail with `-v` or `--json`.
- Collect environment diagnostics with `--bug-report`.
- Re-run with explicit runner image and architecture settings.

## Commands or Patterns

- `act --list`
- `act -v -W .github/workflows/ci-markdown.yaml -j format`
- `act --json -W .github/workflows/ci-markdown.yaml -j lint`
- `act --bug-report`
- `act -P ubuntu-latest=catthehacker/ubuntu:act-latest -j check`

## Failure Modes

- Skipping target discovery and running a non-existent job ID.
- Reading low-detail logs and missing root-cause stack traces.
- Assuming default image/tools are stable across host machines.

## Source Anchors

- /workspace/.tmp/act/cmd/root.go
- /workspace/.tmp/act/cmd/list.go
- /workspace/.tmp/act/README.md

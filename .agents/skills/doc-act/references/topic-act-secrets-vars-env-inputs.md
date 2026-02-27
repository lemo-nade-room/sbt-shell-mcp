# Secrets, Vars, Env, and Inputs

## Purpose

- Inject runtime values safely for local workflow execution.
- Separate sensitive values from ordinary vars/env settings.
- Keep local invocation reproducible without interactive prompts.

## When to Use

- Use when jobs require `secrets.*`, `vars.*`, or custom inputs.
- Use when reproducing CI-only behavior locally.
- Use when you need file-based defaults for repeatable runs.

## Key Steps

- Use `--secret`/`--secret-file` for sensitive values.
- Use `--var`/`--var-file` for non-secret action variables.
- Use `--env`/`--env-file` for container environment values.
- Use `--input`/`--input-file` for action input parameters.

## Commands or Patterns

- `act -s GITHUB_TOKEN=ghp_xxx -W .github/workflows/ci-markdown.yaml`
- `act --secret-file .secrets --var-file .vars push`
- `act --env-file .env --input-file .input pull_request`
- `act --env CI=true --var BUILD_FLAVOR=debug -j check`

## Failure Modes

- Omitting secret values and triggering interactive prompt in CI-like runs.
- Treating vars/env as secrets and leaking them in logs by mistake.
- Reusing stale `.secrets` files between repositories.

## Source Anchors

- /workspace/.tmp/act/cmd/root.go
- /workspace/.tmp/act/cmd/secrets.go
- /workspace/.tmp/act/cmd/input.go

# Config Files and Precedence

## Purpose

- Keep `act` CLI options stable across sessions and developers.
- Explain where `act` reads config from and override precedence.
- Prevent accidental drift between local and team defaults.

## When to Use

- Use when introducing shared `.actrc` conventions.
- Use when troubleshooting "works on my machine" behavior.
- Use when defaults seem ignored after CLI flag changes.

## Key Steps

- Know config read order: XDG config, home `.actrc`, local `.actrc`.
- Remember CLI arguments are appended last and override prior config.
- Keep repo-local `.actrc` minimal and explicit.
- Validate effective behavior with `act --list-options`.

## Commands or Patterns

- `test -f ~/.config/act/actrc && cat ~/.config/act/actrc`
- `test -f ~/.actrc && cat ~/.actrc`
- `test -f .actrc && cat .actrc`
- `act --list-options`
- `act --list --workflows ./.github/workflows/`

## Failure Modes

- Editing the wrong config location and expecting behavior change.
- Duplicated flags across config files causing hidden overrides.
- Mixing local and CI-only options in shared `.actrc`.

## Source Anchors

- /workspace/.tmp/act/cmd/root.go
- /workspace/.tmp/act/cmd/root_test.go

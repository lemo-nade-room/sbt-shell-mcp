# Runner Image Mapping

## Purpose

- Control container image selection per runner label.
- Keep local runs reproducible across machines.
- Avoid tool-missing failures caused by minimal default images.

## When to Use

- Use when workflows depend on language/toolchain preinstalls.
- Use when default image survey output is not checked into config.
- Use when running on hosts with different CPU architecture.

## Key Steps

- Define `-P <runner>=<image>` mappings for used runner labels.
- Persist mappings in `.actrc` for team consistency.
- Pin `--container-architecture` when host/target mismatch matters.
- Revisit mappings when workflow `runs-on` values change.

## Commands or Patterns

- `act -P ubuntu-latest=catthehacker/ubuntu:act-latest`
- `act -P ubuntu-22.04=catthehacker/ubuntu:act-22.04`
- `act --container-architecture linux/amd64 push`

```text
# .actrc example
-P ubuntu-latest=catthehacker/ubuntu:act-latest
-P ubuntu-22.04=catthehacker/ubuntu:act-22.04
```

## Failure Modes

- Relying on implicit defaults and getting different images per machine.
- Using micro images for workflows that need extra toolchains.
- Ignoring architecture and hitting unexpected binary/runtime failures.

## Source Anchors

- /workspace/.tmp/act/cmd/platforms.go
- /workspace/.tmp/act/cmd/root.go

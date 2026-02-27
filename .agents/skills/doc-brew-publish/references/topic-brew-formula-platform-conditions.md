# Platform Conditions for macOS and Linux

## Purpose

- Document platform-specific constraints directly in formula logic.
- Avoid broken installs by guarding unsupported OS or architecture.
- Keep behavior explicit for maintainers and end users.

## When to Use

- Your binary names, checksums, or dependencies differ by platform.
- Linux needs extra dependencies that macOS does not.
- You support only selected macOS versions or CPU targets.

## Key Steps

- Define an explicit support matrix: macOS (arm64/x86_64) and Linux
  (x86_64/arm64).
- Encode platform differences with `on_macos`, `on_linux`, and conditional
  `depends_on`.
- Keep `test do` OS-neutral unless platform behavior must diverge.
- Run install/test on each supported target in CI or dedicated runners.

## Commands or Patterns

- Inspect current host and brew environment:

```bash
brew config
uname -s && uname -m
```

- Run platform-focused checks:

```bash
brew audit --strict yourorg/tap/mcp-server
brew install --verbose yourorg/tap/mcp-server
brew test yourorg/tap/mcp-server
```

- Force source path to expose missing build deps:

```bash
brew reinstall --build-from-source yourorg/tap/mcp-server
```

## Failure Modes

- Hardcoded binary filename ignores architecture suffix.
- Linux formula misses required runtime/build dependencies.
- Test block passes on macOS but uses unavailable commands on Linux.
- Unsupported OS installs proceed until runtime crash instead of formula-time
  failure.

## Source Anchors

- /workspace/.tmp/brew/docs/Homebrew-on-Linux.md
- /workspace/.tmp/brew/docs/Support-Tiers.md

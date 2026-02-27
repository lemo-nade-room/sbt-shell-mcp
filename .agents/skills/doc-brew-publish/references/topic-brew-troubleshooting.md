# Troubleshooting Homebrew Distribution

## Purpose

- Provide a fast diagnostic sequence for install, upgrade, and runtime issues.
- Distinguish formula errors from local environment problems.
- Give maintainers reproducible evidence for fixes.

## When to Use

- Users report `brew install` failures or checksum mismatches.
- Runtime works locally for maintainers but fails after user install.
- Bottle downloads fail or source fallback is unexpectedly triggered.

## Key Steps

- Capture environment facts (`brew config`, OS, arch, formula version).
- Reproduce on a clean shell with verbose install output.
- Validate formula metadata (`url`, `sha256`, bottle block, dependencies).
- Confirm executable health with deterministic smoke tests and explicit binary
  path.

## Commands or Patterns

- Baseline diagnostics:

```bash
brew --version
brew config
brew doctor
brew tap
```

- Reproduce install issue with detail:

```bash
FORMULA="yourorg/tap/mcp-server"
brew update
brew uninstall --force "$FORMULA"
brew install -vd "$FORMULA"
```

- Verify formula and runtime:

```bash
brew cat "$FORMULA"
brew info "$FORMULA"
command -v mcp-server
mcp-server --version
mcp-server --help
```

## Failure Modes

- Outdated local tap checkout keeps old formula revision.
- Proxy/cache returns stale or partial release assets.
- User path executes non-Homebrew binary with same command name.
- Broken post-install assumptions (config directory, writable path, network
  access).

## Source Anchors

- /workspace/.tmp/brew/docs/Homebrew-on-Linux.md
- /workspace/.tmp/brew/docs/Formula-Cookbook.md

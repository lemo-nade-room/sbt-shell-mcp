# Homebrew Distribution Model for MCP Server

## Purpose

- Define a maintainable way to ship an MCP server via Homebrew tap formulas.
- Separate responsibilities between source release, bottle build, and user
  install paths.
- Ensure users can install with one command and verify runtime quickly.

## When to Use

- You need public distribution outside language-specific package managers.
- You want reproducible installs on macOS and Linux with `brew`.
- You need a tap-owned release channel independent from `homebrew/core`.

## Key Steps

- Publish immutable versioned assets (for example `v1.4.0`) in GitHub Releases.
- Update tap formula `url` and `sha256` to match the released archive exactly.
- Build and upload bottles for each supported OS/arch tag.
- Validate new-user install flow on a clean machine (no existing tap checkout).

## Commands or Patterns

- Bootstrap distribution endpoints:

```bash
TAP="yourorg/tap"
FORMULA="$TAP/mcp-server"

brew untap "$TAP" 2>/dev/null || true
brew tap "$TAP" https://github.com/yourorg/homebrew-tap
brew search "$FORMULA"
```

- Install and verify behavior:

```bash
brew install "$FORMULA"
brew info "$FORMULA"
mcp-server --version
```

- Check whether install used bottle or source:

```bash
brew fetch --force --bottle-tag=arm64_sonoma "$FORMULA"
brew reinstall --verbose "$FORMULA"
```

## Failure Modes

- Formula points to mutable assets (`latest.tar.gz`), causing checksum drift.
- User docs reference `brew tap yourorg/tap` but actual repo path is different.
- Runtime dependencies are missing in `depends_on`, install passes but command
  fails.
- One platform has no bottle and silently falls back to slow source build.

## Source Anchors

- /workspace/.tmp/brew/docs/Taps.md
- /workspace/.tmp/brew/docs/Formula-Cookbook.md

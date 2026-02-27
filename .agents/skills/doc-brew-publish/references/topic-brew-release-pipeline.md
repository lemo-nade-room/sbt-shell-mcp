# Release Pipeline for Tap Distribution

## Purpose

- Standardize how each release updates formula metadata and bottles.
- Reduce manual mistakes in checksum, URL, and tag alignment.
- Keep tap history auditable for rollback and support.

## When to Use

- You are tagging a new MCP server version.
- You need repeatable release steps for maintainers or CI.
- You must verify that users can install the new version immediately.

## Key Steps

- Publish release artifacts first, then update formula metadata from those
  artifacts.
- Update formula `url` and `sha256` in tap repository and review diff.
- Run style/audit/install/test checks locally before pushing.
- Build/upload bottles from the committed formula revision and merge bottle
  JSON.

## Commands or Patterns

- Local formula checks before merge:

```bash
TAP="yourorg/tap"
FORMULA="$TAP/mcp-server"

brew style "$FORMULA"
brew audit --strict "$FORMULA"
brew install --build-from-source "$FORMULA"
brew test "$FORMULA"
```

- Bottle workflow (maintainer machine or CI runner):

```bash
brew reinstall --build-bottle "$FORMULA"
brew bottle "$FORMULA"
brew bottle --merge --write --no-commit *.json
```

- Final release verification:

```bash
brew update
brew upgrade "$FORMULA"
mcp-server --version
brew info "$FORMULA"
```

## Failure Modes

- Formula is merged before release artifact upload completes (404 on install).
- `sha256` is copied from a local tarball that differs from release asset.
- Bottle JSON is generated from uncommitted local changes.
- CI only tests upgrades, but first-time install path is broken.

## Source Anchors

- /workspace/.tmp/brew/docs/How-to-Create-and-Maintain-a-Tap.md
- /workspace/.tmp/brew/docs/Manpage.md

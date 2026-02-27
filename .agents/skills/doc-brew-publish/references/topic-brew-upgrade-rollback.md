# Upgrade and Rollback Playbook

## Purpose

- Provide a safe procedure for upgrading users to new formula versions.
- Define a quick rollback path when releases are faulty.
- Keep support response consistent across maintainers.

## When to Use

- Shipping a new MCP server version to existing users.
- Handling regressions after release.
- Coordinating incident response for broken bottles or bad checksums.

## Key Steps

- Stage upgrade on a clean machine and verify command behavior.
- Publish release notes with expected version and breaking changes.
- If regression appears, revert formula commit and republish corrected metadata.
- Confirm users can install a known-good version and pin it.

## Commands or Patterns

- Upgrade validation:

```bash
FORMULA="yourorg/tap/mcp-server"
brew update
brew outdated | rg mcp-server || true
brew upgrade "$FORMULA"
mcp-server --version
```

- Rollback options for maintainers and users:

```bash
brew extract --version=1.3.2 mcp-server yourorg/tap
brew uninstall "$FORMULA"
brew install yourorg/tap/mcp-server@1.3.2
brew pin yourorg/tap/mcp-server@1.3.2
```

- Verify active version after rollback:

```bash
brew list --versions | rg mcp-server
mcp-server --version
```

## Failure Modes

- Formula rollback commit is merged but bottle references remain broken.
- Users run `brew upgrade` before tap update propagates to their local checkout.
- Versioned formula exists, but install instructions still target unversioned
  name.
- Pinning guidance is missing, so users auto-upgrade back to bad version.

## Source Anchors

- /workspace/.tmp/brew/docs/Formula-Cookbook.md
- /workspace/.tmp/brew/docs/Bottles.md

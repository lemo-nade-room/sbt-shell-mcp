# End-User Install and Verification Flow

## Purpose

- Give end users a copy-paste install path with immediate verification.
- Reduce support load by defining expected post-install checks.
- Make uninstall and cleanup straightforward.

## When to Use

- Publishing user documentation for first-time installation.
- Triaging user reports that "install succeeded but command fails".
- Preparing acceptance checks before announcing a release.

## Key Steps

- Show the shortest successful path: tap, install, version check.
- Add one offline-safe smoke test that does not require secrets.
- Include recovery commands that reset only this formula.
- Document expected output shape (for example semantic version string).

## Commands or Patterns

- First-time user flow:

```bash
TAP="yourorg/tap"
FORMULA="$TAP/mcp-server"

brew tap "$TAP"
brew install "$FORMULA"
mcp-server --version
```

- Functional smoke test (example):

```bash
mcp-server --help
mcp-server healthcheck
```

- Recovery flow for users:

```bash
brew update
brew uninstall --force "$FORMULA"
brew install "$FORMULA"
```

## Failure Modes

- Users skip `brew tap` and install wrong formula name.
- Shell session is stale, so binary path is not yet in active session.
- Documentation references old command flags removed in new versions.
- Smoke test requires network/secrets but docs present it as offline-safe.

## Source Anchors

- /workspace/.tmp/brew/docs/MCP-Server.md
- /workspace/.tmp/brew/docs/Taps.md

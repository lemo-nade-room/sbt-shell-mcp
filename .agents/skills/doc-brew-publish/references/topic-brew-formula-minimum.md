# Minimum Formula for MCP Binary

## Purpose

- Define the smallest valid formula that still supports real users.
- Ensure formula fields are complete enough for stable automation.
- Keep first release simple while preserving upgrade path.

## When to Use

- Packaging an MCP binary for Homebrew for the first time.
- Replacing a complex formula with a minimal baseline.
- Teaching contributors the required formula structure.

## Key Steps

- Set mandatory metadata: `desc`, `homepage`, `url`, `sha256`, `license`.
- Install the executable into `bin` and any required assets.
- Add a short `test do` that validates a deterministic command.
- Run style/audit/install/test before opening a release PR.

## Commands or Patterns

- Create starter formula and inspect it:

```bash
brew create \
  https://github.com/yourorg/mcp-server/archive/refs/tags/v1.0.0.tar.gz \
  --tap=yourorg/tap
brew edit yourorg/tap/mcp-server
brew cat yourorg/tap/mcp-server
```

- Validate minimum quality bar:

```bash
brew style yourorg/tap/mcp-server
brew audit --strict --new-formula yourorg/tap/mcp-server
brew install --build-from-source yourorg/tap/mcp-server
brew test yourorg/tap/mcp-server
```

- Confirm install payload:

```bash
brew list --verbose yourorg/tap/mcp-server
command -v mcp-server
```

## Failure Modes

- Missing or incorrect `license` blocks policy checks.
- Formula installs files outside expected `prefix` layout.
- Test block is empty or depends on network/external services.
- URL points to generated assets that are regenerated per request.

## Source Anchors

- /workspace/.tmp/brew/docs/Formula-Cookbook.md
- /workspace/.tmp/brew/docs/Manpage.md

# Tap Bootstrap for User-Facing Distribution

## Purpose

- Create a clean tap foundation for shipping and evolving formulas.
- Align repository layout with Homebrew conventions from day one.
- Minimize onboarding friction for new maintainers.

## When to Use

- Starting a new tap for MCP server distribution.
- Migrating from ad-hoc formula files to a managed tap repository.
- Standardizing ownership and automation for release operations.

## Key Steps

- Create tap with `brew tap-new` under the target org/repo name.
- Add the first formula and run style/audit/test checks.
- Push tap repository and validate remote install from a clean state.
- Document one canonical tap URL and one formula name for users.

## Commands or Patterns

- Create and initialize tap locally:

```bash
brew tap-new yourorg/tap
cd $(brew --repository yourorg/tap)
ls Formula
git remote -v
```

- Add formula and validate:

```bash
brew create \
  https://github.com/yourorg/mcp-server/archive/refs/tags/v1.0.0.tar.gz \
  --tap=yourorg/tap
brew style yourorg/tap/mcp-server
brew audit --strict yourorg/tap/mcp-server
brew test yourorg/tap/mcp-server
```

- End-to-end bootstrap check:

```bash
brew untap yourorg/tap || true
brew tap yourorg/tap https://github.com/yourorg/homebrew-tap
brew install yourorg/tap/mcp-server
```

## Failure Modes

- Tap repo name does not match `homebrew-<tap>` convention expectations.
- Formula file/class naming mismatch (`mcp-server.rb` vs `McpServer`).
- Branch protection is missing, allowing direct pushes to formula history.
- Users follow outdated tap URL from old documentation.

## Source Anchors

- /workspace/.tmp/brew/docs/How-to-Create-and-Maintain-a-Tap.md
- /workspace/.tmp/brew/Library/Homebrew/dev-cmd/tap-new.rb

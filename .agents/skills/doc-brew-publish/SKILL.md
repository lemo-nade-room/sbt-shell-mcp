---
name: doc-brew-publish
description: Usage-first documentation for publishing and operating a custom MCP server through Homebrew Tap and Formula on macOS and Linux. Use when you need install, upgrade, bottle, and troubleshooting guidance for end users and operators.
---

# Doc Brew Publish

Use this skill to document and operate Homebrew distribution for a custom MCP
server.

## INDEX

- Distribution model: `references/topic-brew-distribution-model.md`
- Tap bootstrap: `references/topic-brew-tap-bootstrap.md`
- Formula minimum: `references/topic-brew-formula-minimum.md`
- Platform conditions: `references/topic-brew-formula-platform-conditions.md`
- Bottles strategy: `references/topic-brew-bottles-strategy.md`
- Release pipeline: `references/topic-brew-release-pipeline.md`
- User install flow: `references/topic-brew-install-user-flow.md`
- Upgrade and rollback: `references/topic-brew-upgrade-rollback.md`
- Troubleshooting: `references/topic-brew-troubleshooting.md`
- Supply-chain security: `references/topic-brew-security-supply-chain.md`

## Workflow

1. Confirm package naming and tap naming.
2. Read distribution model and formula minimum docs.
3. Read bottle and release docs before publishing.
4. Use install/upgrade/troubleshooting docs for operator runbooks.

## Constraints

- Keep content usage-first.
- Avoid maintainer-only internals unless required for user impact.
- Prefer examples that work on both macOS and Linux.

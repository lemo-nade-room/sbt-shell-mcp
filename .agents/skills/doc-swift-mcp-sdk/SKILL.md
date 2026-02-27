---
name: doc-swift-mcp-sdk
description: Usage-first documentation for building and operating MCP servers with the Swift MCP SDK, starting from stdio and extending to HTTP transports. Use when implementing tools/resources/prompts and production-safe transport behavior.
---

# Doc Swift MCP SDK

Use this skill for practical Swift MCP server implementation guidance.

## INDEX

- Overview and versioning:
  `references/topic-mcp-swift-overview-and-versioning.md`
- Quickstart stdio: `references/topic-mcp-swift-quickstart-stdio-server.md`
- Server core: `references/topic-mcp-swift-server-core.md`
- Tools/resources/prompts:
  `references/topic-mcp-swift-tools-resources-prompts.md`
- Transport matrix: `references/topic-mcp-swift-transports-matrix.md`
- Stateful HTTP + SSE: `references/topic-mcp-swift-stateful-http-sse.md`
- Stateless HTTP: `references/topic-mcp-swift-stateless-http.md`
- Cancellation/progress: `references/topic-mcp-swift-cancellation-progress.md`
- Security/validation: `references/topic-mcp-swift-security-validation.md`
- Conformance boundary: `references/topic-mcp-swift-conformance-boundary.md`
- Troubleshooting: `references/topic-mcp-swift-troubleshooting.md`

## Workflow

1. Build a minimal stdio server.
2. Add handlers for tools/resources/prompts.
3. Choose transport mode by deployment constraints.
4. Add validation, cancellation, and conformance checks.

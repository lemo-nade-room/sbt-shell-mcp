# Transport Matrix and Selection

## Purpose

- Help teams choose the correct MCP transport for local, LAN, and internet
  deployments.
- Map tradeoffs across stdio, stateless HTTP, and stateful HTTP/SSE.
- Define deployment checks per transport choice.

## When to Use

- Selecting transport architecture for a new server.
- Migrating from stdio to HTTP.
- Reviewing reliability requirements (streaming, resumability, session control).

## Key Steps

- Decide if you need server-initiated messages:
  - No: `StatelessHTTPServerTransport`
  - Yes: `StatefulHTTPServerTransport` (SSE)
- If local single-process integration is enough, prefer `StdioTransport`.
- Match validation pipeline to your security boundary (localhost vs cloud).
- Deployment checks:
  - Transport-specific headers are validated in integration tests.
  - Reconnect behavior is tested for SSE mode.
  - One rollback path exists (e.g., stateless fallback endpoint).

## Commands or Patterns

```swift
import MCP

// Local process bridge
let stdio = StdioTransport()

// Simple request-response HTTP
let stateless = StatelessHTTPServerTransport()

// Full MCP Streamable HTTP with session + SSE
let stateful = StatefulHTTPServerTransport(retryInterval: 2000)
```

```bash
# CI matrix sample
swift test --filter HTTPServerTransportTests
swift test --filter StdioTransportTests
```

## Failure Modes

- Picking stateless HTTP when clients need server-initiated notifications.
- Using stateful SSE without reconnect testing (`Last-Event-Id` path).
- Reusing localhost-only origin rules in public deployment.
- Treating transport swap as config-only while handlers assume stream semantics.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transport.swift
- /workspace/.tmp/swift-sdk/README.md

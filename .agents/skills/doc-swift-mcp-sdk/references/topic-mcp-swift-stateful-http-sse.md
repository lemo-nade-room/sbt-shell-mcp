# Stateful HTTP and SSE

## Purpose

- Document full Streamable HTTP mode: session IDs, SSE streams, and
  resumability.
- Provide concrete request-header requirements for interoperable clients.
- Define deployment checks for reconnection and session lifecycle.

## When to Use

- Clients require server-initiated notifications/requests.
- You need resumable streams via `Last-Event-Id`.
- You operate remote MCP servers over HTTP with explicit session control.

## Key Steps

- Use `StatefulHTTPServerTransport` and keep a stable session ID generator.
- Handle `POST` for JSON-RPC, `GET` for standalone SSE stream, `DELETE` for
  session termination.
- Return/forward `Mcp-Session-Id` on initialize and follow-up requests.
- Keep default SSE priming/retry behavior unless validated otherwise.
- Deployment checks:
  - Initialize returns session header and SSE stream successfully.
  - Reconnect with `Last-Event-Id` replays expected events.
  - Duplicate GET stream attempts return `409`.
  - Session delete invalidates future requests.

## Commands or Patterns

```swift
import MCP

let transport = StatefulHTTPServerTransport(
    sessionIDGenerator: UUIDSessionIDGenerator(),
    retryInterval: 2000
)
let server = Server(name: "acme.sse", version: "1.0.0")
try await server.start(transport: transport)
```

```bash
# POST initialize (framework endpoint example)
curl -i http://localhost:3001/mcp -X POST \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"cli","version":"0.1.0"}}}'

# GET standalone SSE stream
curl -N -i http://localhost:3001/mcp \
  -H 'Accept: text/event-stream' \
  -H 'Mcp-Session-Id: <session-id>'
```

## Failure Modes

- Missing `Accept: text/event-stream` for GET or POST in SSE mode (`406`).
- Session header mismatch causing `404 Not Found` from `SessionValidator`.
- Running behind proxies that buffer/close SSE unexpectedly.
- Not testing reconnect path, leading to silent event loss on network blips.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transports/HTTPServer/StatefulHTTPServerTransport.swift
- /workspace/.tmp/swift-sdk/Tests/MCPTests/HTTPServerTransportTests.swift

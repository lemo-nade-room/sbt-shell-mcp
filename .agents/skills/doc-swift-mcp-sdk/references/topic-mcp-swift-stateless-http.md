# Stateless HTTP Transport

## Purpose

- Show how to run MCP over plain HTTP request/response without SSE or session
  state.
- Provide concrete validation and framework adapter patterns.
- Add release checks for deterministic API behavior.

## When to Use

- API gateway style deployments where each POST is independent.
- Environments that cannot keep long-lived SSE connections.
- Systems where server-initiated notifications are not required.

## Key Steps

- Instantiate `StatelessHTTPServerTransport`.
- In your HTTP framework, map incoming requests to `HTTPRequest` and return
  `HTTPResponse`.
- Ensure POST requests send valid JSON-RPC with
  `Content-Type: application/json`.
- Keep default validators unless you explicitly replace them.
- Deployment checks:
  - Non-POST methods return `405`.
  - Notification/response POST returns `202` and request POST returns JSON
    `200`.
  - Accept/content-type errors are verified (`406`/`415`) in tests.

## Commands or Patterns

```swift
import MCP

let transport = StatelessHTTPServerTransport()
let server = Server(name: "acme.http", version: "1.0.0")
try await server.start(transport: transport)

// Adapter example in your route handler:
func handle(
    method: String,
    headers: [String: String],
    body: Data?
) async -> HTTPResponse {
    await transport.handleRequest(
        HTTPRequest(method: method, headers: headers, body: body)
    )
}
```

```bash
# Example local request contract test
curl -i http://localhost:3001/mcp -X POST \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json' \
  --data '{"jsonrpc":"2.0","id":1,"method":"ping","params":{}}'
```

## Failure Modes

- Expecting SSE/notifications in a transport that intentionally drops
  server-initiated messages.
- Missing `Accept: application/json`, causing unexpected `406` in clients.
- Blocking HTTP worker threads while awaiting long-running server handlers.
- Not timing out waiting requests during shutdown.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transports/HTTPServer/StatelessHTTPServerTransport.swift
- /workspace/.tmp/swift-sdk/README.md

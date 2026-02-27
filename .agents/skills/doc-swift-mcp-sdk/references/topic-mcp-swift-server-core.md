# Server Core API

## Purpose

- Document the core `Server` lifecycle (`start`, handlers, `notify`, `stop`)
  with production-ready patterns.
- Show how to wire handlers using real SDK method types.
- Provide a deployment checklist for startup/shutdown reliability.

## When to Use

- Building a Swift MCP server from scratch.
- Refactoring ad-hoc handler registration into a predictable structure.
- Preparing production startup/shutdown behavior.

## Key Steps

- Initialize `Server` with explicit capabilities that match implemented
  handlers.
- Register method and notification handlers before serving traffic.
- Start with a transport, then block/wait using your runtime/service manager.
- Always call `stop()` on shutdown to cancel pending tasks and close transport.
- Deployment checks:
  - Startup succeeds and logs server name/version.
  - SIGTERM/SIGINT triggers graceful stop without orphaned tasks.
  - One end-to-end `initialize -> request -> response` path is tested in CI.

## Commands or Patterns

```swift
import Foundation
import MCP

let server = Server(
    name: "acme.mcp",
    version: "1.0.0",
    capabilities: .init(
        tools: .init(listChanged: true),
        resources: .init(subscribe: true, listChanged: true),
        prompts: .init(listChanged: true)
    ),
    configuration: .strict
)

await server.withMethodHandler(Ping.self) { _ in
    Empty()
}

await server.onNotification(CancelledNotification.self) { message in
    FileHandle.standardError.write(
        Data("cancel request id=\(message.params.requestId)\n".utf8)
    )
}

let transport = StdioTransport()
try await server.start(transport: transport)

// ... run service loop ...
await server.stop()
```

```bash
# Pre-deploy sanity
swift build --configuration release
swift test --parallel
```

## Failure Modes

- Enabling capabilities but forgetting to register corresponding handlers.
- Skipping graceful shutdown, leaving hung requests during deploy/restart.
- Running non-strict mode unintentionally and accepting invalid client behavior.
- Registering handlers after traffic starts, causing intermittent
  method-not-found errors.
- Writing logs to stdout when using `StdioTransport`, which corrupts protocol
  frames.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Server/Server.swift
- /workspace/.tmp/swift-sdk/Tests/MCPTests/ServerTests.swift

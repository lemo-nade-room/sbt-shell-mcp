# Quickstart Stdio Server

## Purpose

- Provide a minimal, working stdio MCP server flow for local development.
- Keep setup small while still production-conscious (strict mode + checks).
- Offer copy/paste commands to get from zero to validated server.

## When to Use

- Building local MCP servers for editor/CLI integration.
- Prototyping server behavior before HTTP deployment.
- Smoke-testing handler logic quickly in CI.

## Key Steps

- Add the Swift SDK dependency and import `MCP`.
- Build a strict server with at least one handler.
- Start with `StdioTransport()` and verify newline-delimited JSON-RPC flow.
- Add one automated test using a mock/in-memory transport before release.
- Deployment checks:
  - `swift build` and `swift test` pass in clean environment.
  - Process exits cleanly when stdin closes.
  - No logs are written to stdout (stdout is reserved for protocol frames).

## Commands or Patterns

```swift
import MCP

let server = Server(
    name: "quickstart.stdio",
    version: "0.1.0",
    capabilities: .init(tools: .init()),
    configuration: .strict
)

await server.withMethodHandler(ListTools.self) { _ in
    .init(tools: [])
}

let transport = StdioTransport()
try await server.start(transport: transport)
await server.waitUntilCompleted()
```

```bash
# Build and run
swift build
swift run --list-executables
swift run <your-server-executable>

# Test
swift test
```

## Failure Modes

- Printing diagnostics to stdout corrupts JSON-RPC framing over stdio.
- Missing newline delimiters in custom transport adapters.
- Assuming client initializes first when strict mode is disabled in production.
- Forgetting to close resources on EOF, leaving zombie processes.
- Copying `swift run mcp-everything-server` from SDK examples without defining
  that product in your own package.

## Source Anchors

- /workspace/.tmp/swift-sdk/README.md
- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Transports/StdioTransport.swift

# Troubleshooting Swift MCP SDK

## Purpose

- Provide fast diagnosis steps for common Swift MCP runtime and protocol
  failures.
- Focus on actionable commands and log-driven triage.
- Minimize time-to-recovery during incidents and deployments.

## When to Use

- MCP client cannot initialize or call methods reliably.
- HTTP/SSE transport behaves inconsistently in staging/production.
- CI shows flaky transport/conformance failures.

## Key Steps

- Reproduce with the smallest path (`swift test`, then single endpoint/request).
- Capture request/response headers and JSON-RPC payload shape.
- Validate protocol version/session headers and content types.
- Isolate transport from handler logic (use simple ping/tool echo).
- Deployment checks:
  - Healthcheck confirms endpoint/process before traffic switch.
  - Structured logs include request ID and transport mode.
  - Rollback procedure is tested (previous image/config).

## Commands or Patterns

```bash
# Baseline verification
swift --version
swift package resolve
swift build
swift test

# Focused transport/protocol suites
swift test --filter HTTPServerTransportTests
swift test --filter StdioTransportTests
swift test --filter ProgressTests
swift test --filter CancellationTests
```

```bash
# HTTP header/path triage (stateful endpoint example)
curl -i http://localhost:3001/mcp -X POST \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"diag","version":"0.1.0"}}}'
```

```bash
# Conformance check for interop regressions
cd /workspace/.tmp/swift-sdk && ./scripts/run-conformance.sh --mode both
```

## Failure Modes

- Mixing stdout logs with stdio transport payload output.
- Missing `Mcp-Session-Id` on stateful follow-up requests.
- Proxy/load-balancer buffering SSE and breaking stream delivery.
- Debugging only app logic while transport validation is failing first.

## Source Anchors

- /workspace/.tmp/swift-sdk/Tests/MCPTests
- /workspace/.tmp/swift-sdk/README.md

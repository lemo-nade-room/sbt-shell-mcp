# Swift MCP SDK Overview and Versioning

## Purpose

- Explain what the Swift SDK provides on the server side and how version
  negotiation works.
- Give a repeatable baseline for local build/test and release gating.
- Prevent protocol-version drift between your server, tests, and MCP clients.

## When to Use

- You are creating a new MCP server in Swift and need a stable starting point.
- You are upgrading SDK/spec versions and want a safe rollout plan.
- You are defining CI checks for protocol compatibility.

## Key Steps

- Confirm local toolchain and package health:
  - `swift --version` (Swift 6.0+ expected)
  - `swift package resolve`
  - `swift build`
- Check supported protocol versions in `Version.supported` and decide your
  rollout target.
- Start with `Version.latest` unless you must pin for backward compatibility.
- Deployment checks:
  - Build and test pass on macOS and Linux target images.
  - Initialize flow succeeds with both latest and one older supported version.
  - Logs expose negotiated version for each client session.

## Commands or Patterns

```bash
# Local validation before shipping
swift --version
swift package resolve
swift build
swift test
```

```swift
import MCP

let server = Server(
    name: "acme.mcp",
    version: "1.2.0",
    capabilities: .init(tools: .init(listChanged: true))
)

// Use latest unless your client fleet requires a pinned older version.
let preferredVersion = Version.latest
print("Supported: \(Version.supported.sorted())")
print("Preferred: \(preferredVersion)")
```

```bash
# Quick deployment gate (example CI step)
swift build --configuration release && swift test
```

## Failure Modes

- Assuming one protocol version: older clients can fail initialize or capability
  parsing.
- Upgrading SDK without CI verification on both OS targets.
- Forgetting to pin package version in production images, causing accidental
  drift.
- Not logging negotiated version, making incompatibility incidents hard to
  debug.

## Source Anchors

- /workspace/.tmp/swift-sdk/README.md
- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Versioning.swift

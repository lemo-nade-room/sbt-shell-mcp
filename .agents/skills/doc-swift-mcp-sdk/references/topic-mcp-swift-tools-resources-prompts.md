# Tools Resources Prompts Implementation

## Purpose

- Show practical handler implementations for `tools/*`, `resources/*`, and
  `prompts/*`.
- Keep contracts explicit (schema, URI conventions, prompt arguments).
- Add deployment checks for compatibility and behavioral regressions.

## When to Use

- Implementing core MCP server features consumed by AI clients.
- Standardizing handler patterns across a team.
- Preparing contract/integration tests for release.

## Key Steps

- Define and document tool input schema (`Tool.inputSchema`) before coding
  business logic.
- Keep resource URIs stable and versioned if needed (`resource://domain/path`).
- Ensure prompt arguments align with real client usage and are validated.
- Register all handlers with `withMethodHandler` on server startup.
- Deployment checks:
  - `list` and `get/call/read` methods all return spec-valid payloads.
  - Unknown tool/resource/prompt returns clear MCP error.
  - At least one contract test validates payload shape.

## Commands or Patterns

```swift
import MCP

await server.withMethodHandler(ListTools.self) { _ in
    .init(tools: [
        Tool(
            name: "sum",
            description: "Add two integers",
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object([
                    "a": .object(["type": .string("integer")]),
                    "b": .object(["type": .string("integer")])
                ]),
                "required": .array([.string("a"), .string("b")])
            ])
        )
    ])
}

await server.withMethodHandler(CallTool.self) { params in
    guard params.name == "sum",
          let a = params.arguments?["a"]?.intValue,
          let b = params.arguments?["b"]?.intValue else {
        throw MCPError.invalidParams("Invalid tool call")
    }
    return .init(content: [.text("\(a + b)")], isError: false)
}

await server.withMethodHandler(ListResources.self) { _ in
    .init(resources: [
        Resource(
            name: "Build Info",
            uri: "resource://system/build",
            mimeType: "application/json"
        )
    ])
}

await server.withMethodHandler(ReadResource.self) { params in
    guard params.uri == "resource://system/build" else {
        throw MCPError.invalidParams("Unknown resource")
    }
    return .init(contents: [
        .text(
            "{\"version\":\"1.0.0\"}",
            uri: params.uri,
            mimeType: "application/json"
        )
    ])
}

await server.withMethodHandler(ListPrompts.self) { _ in
    .init(prompts: [
        Prompt(
            name: "release-summary",
            description: "Generate release summary"
        )
    ])
}

await server.withMethodHandler(GetPrompt.self) { params in
    guard params.name == "release-summary" else {
        throw MCPError.invalidParams("Unknown prompt")
    }
    return .init(
        description: "Release summary",
        messages: [.user(.text(text: "Summarize latest release notes"))]
    )
}
```

```bash
# Regression-focused checks
swift test --filter ServerTests
```

## Failure Modes

- Schemas that do not match actual argument parsing logic.
- Resource URI churn breaking cached client references.
- Prompt argument names changed without client-side update.
- Returning plain strings for errors instead of structured MCP errors.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Server/Tools.swift
- /workspace/.tmp/swift-sdk/Sources/MCP/Server/Resources.swift

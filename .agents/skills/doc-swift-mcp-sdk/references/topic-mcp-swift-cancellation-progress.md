# Cancellation and Progress

## Purpose

- Describe practical cancellation and progress patterns for long-running
  operations.
- Ensure handlers remain responsive under user aborts and timeouts.
- Add deployment checks so partial work does not leak resources.

## When to Use

- Tool/resource handlers can take more than a few seconds.
- Clients need progress UI updates.
- You want predictable cancellation semantics in production.

## Key Steps

- Read incoming `progressToken` from `_meta` where available.
- Emit `ProgressNotification` updates at coarse, meaningful milestones.
- Honor cancellation notifications and stop work quickly when safe.
- Ensure canceled work returns deterministic status/errors.
- Deployment checks:
  - Canceled requests free threads/tasks and temporary resources.
  - Progress updates are monotonic and include final completion event.
  - Load tests show no task buildup after repeated cancel operations.

## Commands or Patterns

```swift
import Foundation
import MCP

await server.withMethodHandler(CallTool.self) { params in
    let token = params._meta?.progressToken

    if let token {
        try await server.notify(
            ProgressNotification.message(
                .init(
                    progressToken: token,
                    progress: 0,
                    total: 100,
                    message: "started"
                )
            )
        )
    }

    for step in [25, 50, 75, 100] {
        try await Task.sleep(for: .milliseconds(150))
        if Task.isCancelled {
            throw CancellationError()
        }

        if let token {
            try await server.notify(
                ProgressNotification.message(
                    .init(
                        progressToken: token,
                        progress: Double(step),
                        total: 100
                    )
                )
            )
        }
    }

    return .init(content: [.text("completed")], isError: false)
}

await server.onNotification(CancelledNotification.self) { message in
    let reason = message.params.reason ?? "n/a"
    FileHandle.standardError.write(
        Data(
            "cancel requested id=\(message.params.requestId) reason=\(reason)\n"
                .utf8
        )
    )
}
```

```bash
# Run focused tests around cancellation/progress behavior
swift test --filter ProgressTests
swift test --filter CancellationTests
```

## Failure Modes

- Emitting noisy, high-frequency progress updates that saturate transport.
- Ignoring `Task.isCancelled` in CPU-heavy loops.
- Using non-unique progress tokens across active requests.
- Reporting completion after cancellation, confusing client state machines.
- Logging cancellation to stdout in stdio mode and corrupting message frames.

## Source Anchors

- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Utilities/Cancellation.swift
- /workspace/.tmp/swift-sdk/Sources/MCP/Base/Utilities/Progress.swift

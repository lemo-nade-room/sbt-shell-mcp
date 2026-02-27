# Pkl Swift Overview

## Purpose

- Explain the default runtime flow: Pkl module -> evaluator -> decoded Swift
  type.
- Give a production baseline that works the same in local dev and CI.
- Separate "Pkl evaluation errors" from "Swift decoding errors" during incident
  triage.

## When to Use

- Use when configuration changes should not require rebuilding the app binary.
- Use when config files must stay reviewable but still decode into strict Swift
  models.
- Use when multiple environments share one schema with different values.

## Key Steps

- Add `PklSwift` to `Package.swift` and install the `pkl` CLI on build agents.
- Define one schema module (for shape) and one environment module (for values).
- Evaluate with `withEvaluator` and decode with `evaluateModule(..., as:)`.
- Validate critical fields during startup and stop boot on invalid config.

## Commands or Patterns

```swift
import Foundation
import PklSwift

struct AppConfig: Decodable {
  let serviceName: String
  let baseURL: URL
  let timeoutSeconds: Int
}

@main
struct Main {
  static func main() async throws {
    let cfg: AppConfig = try await withEvaluator { evaluator in
      try await evaluator.evaluateModule(
        source: .path("config/AppConfig.pkl"),
        as: AppConfig.self
      )
    }
    print("Loaded \(cfg.serviceName) -> \(cfg.baseURL)")
  }
}
```

```pkl
// config/AppConfig.pkl
serviceName = "billing-api"
baseURL = "https://api.example.com"
timeoutSeconds = 10
```

Pattern: keep Pkl field names aligned with Swift properties; introduce
`CodingKeys` only when renaming is unavoidable.

## Failure Modes

- Model mismatch: Pkl exports `timeout` but Swift expects `timeoutSeconds`.
- Wrong eval API usage: calling older sync-style snippets against async-only
  APIs.
- Working-directory coupling: relative `.path(...)` breaks in CI/container
  entrypoints.
- Startup ambiguity: app continues after config decode failure instead of
  exiting.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/index.adoc
- /workspace/.tmp/pkl-swift/README.adoc

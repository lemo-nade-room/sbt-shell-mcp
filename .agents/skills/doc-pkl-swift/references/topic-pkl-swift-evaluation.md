# Evaluation Patterns in Pkl Swift

## Purpose

- Show the current async evaluation APIs used in app code and tests.
- Document evaluator lifecycle patterns that avoid leaked subprocesses.
- Make runtime inputs (`properties`, `env`) explicit and testable.

## When to Use

- Use when loading typed config from Pkl at process startup.
- Use when one process evaluates multiple modules with shared options.
- Use when runtime values must be injected without relying on ambient shell
  state.

## Key Steps

- Prefer `withEvaluator` for automatic lifecycle management.
- Decode with `evaluateModule(source:as:)` into strict `Decodable` models.
- Pass dynamic values via `EvaluatorOptions(properties:..., env:...)`.
- Use `evaluateOutputValue(source:asType:)` to inspect output before model
  decode.

## Commands or Patterns

```swift
import Foundation
import PklSwift

struct DbConfig: Decodable {
  let host: String
  let port: Int
  let useTLS: Bool
}

@main
struct Main {
  static func main() async throws {
    var options = EvaluatorOptions.preconfigured
    options.properties = ["dbHost": "db.internal"]

    let db: DbConfig = try await withEvaluator(options: options) { evaluator in
      try await evaluator.evaluateModule(
        source: .path("config/DbConfig.pkl"),
        as: DbConfig.self
      )
    }

    print("DB: \(db.host):\(db.port) tls=\(db.useTLS)")
  }
}
```

```swift
// Pattern: evaluate to raw value first when debugging schema drift
let raw: [String: PklAny] = try await withEvaluator { evaluator in
  try await evaluator.evaluateOutputValue(
    source: .path("config/DbConfig.pkl"),
    asType: [String: PklAny].self
  )
}
```

```pkl
// config/DbConfig.pkl
host = "db.internal"
port = 5432
useTLS = true
```

## Failure Modes

- Copying older sync snippets (`Evaluator()`, non-`await` API calls) into modern
  code.
- Reusing one global evaluator across unrelated workloads without clear
  ownership.
- Skipping `evaluateOutputValue` inspection and debugging the wrong layer.
- Treating evaluation failure as a silent default in critical startup paths.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/evaluation.adoc
- /workspace/.tmp/pkl-swift/Sources/PklSwift/Evaluator.swift

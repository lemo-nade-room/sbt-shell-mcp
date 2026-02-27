# Troubleshooting Pkl Swift

## Purpose

- Provide a deterministic checklist to isolate failures quickly.
- Cut recovery time for CI/startup incidents by checking the right layer first.
- Standardize evidence collection so reports are actionable.

## When to Use

- Use when evaluation throws and stack traces are not enough.
- Use when config works locally but fails in CI/container startup.
- Use when decode errors indicate schema/model mismatch.

## Key Steps

- Confirm toolchain versions and working directory first.
- Validate the target module directly with `pkl eval`.
- Reproduce in Swift with `evaluateOutputValue(..., asType:)` before typed
  decoding.
- Minimize to one module and one model to isolate root cause.

## Commands or Patterns

```bash
swift --version
pkl --version
pwd
ls -la config
pkl eval config/AppConfig.pkl
```

```swift
import PklSwift

@main
struct Main {
  static func main() async throws {
    do {
      let raw: [String: PklAny] = try await withEvaluator { evaluator in
        try await evaluator.evaluateOutputValue(
          source: .path("config/AppConfig.pkl"),
          asType: [String: PklAny].self
        )
      }
      print("RAW_KEYS=\(raw.keys.sorted())")
    } catch {
      print("Evaluation failed: \(error)")
      throw error
    }
  }
}
```

```swift
// Then decode only after raw output looks correct.
let cfg: AppConfig = try await withEvaluator { evaluator in
  try await evaluator.evaluateModule(
    source: .path("config/AppConfig.pkl"),
    as: AppConfig.self
  )
}
```

## Failure Modes

- Relative paths depend on IDE working directory and fail in CI shell.
- `pkl` CLI version differs between local and CI, changing behavior.
- Error handling swallows root cause and only prints generic messages.
- Teams skip raw output inspection and debug model code first.

## Source Anchors

- /workspace/.tmp/pkl-swift/Tests/PklSwiftTests/EvaluatorTest.swift
- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/evaluation.adoc

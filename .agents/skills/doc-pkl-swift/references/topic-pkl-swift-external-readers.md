# External Readers Integration

## Purpose

- Explain when to register external readers backed by separate executables.
- Provide a safe integration shape for custom URI schemes and controlled IO.
- Keep external data access explicit, testable, and auditable.

## When to Use

- Use when Pkl must read values via custom schemes such as `secret:`.
- Use when access policy must be centralized in one reader executable.
- Use when integration tests need deterministic fake reader output.

## Key Steps

- Define a scheme and strict ownership policy (`secret:` read-only, no wildcard
  lookup).
- Register external reader executables with
  `EvaluatorOptions.externalResourceReaders` or `externalModuleReaders`.
- Whitelist schemes in `allowedResources` / `allowedModules`.
- Test allowed, denied, timeout, and malformed-reader responses.

## Commands or Patterns

```pkl
// config/AppConfig.pkl
secretToken = read("secret:service-token")
```

```swift
import Foundation
import PklSwift

struct AppConfig: Decodable {
  let secretToken: String
}

@main
struct Main {
  static func main() async throws {
    var options = EvaluatorOptions.preconfigured
    options.allowedResources = (options.allowedResources ?? []) + ["secret:"]
    options.externalResourceReaders = [
      "secret": ExternalReader(executable: "./bin/secret-reader")
    ]

    let cfg: AppConfig = try await withEvaluator(options: options) { evaluator in
      try await evaluator.evaluateModule(
        source: .path("config/AppConfig.pkl"),
        as: AppConfig.self
      )
    }
    print("token length=\(cfg.secretToken.count)")
  }
}
```

```bash
# Reader process must exist and be executable by the app process.
chmod +x ./bin/secret-reader
```

Pattern: return only required payload bytes from the reader and never log secret
values.

## Failure Modes

- `allowedResources` misses `secret:`, so reads fail despite reader
  registration.
- Reader executable path is wrong or missing execute permission.
- Reader behavior is non-deterministic, causing flaky tests and deploy drift.
- Secret payload is logged during debug output or exception handling.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/external-readers.adoc
- /workspace/.tmp/pkl-swift/Sources/PklSwift

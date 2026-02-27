# Code Generation and Model Mapping

## Purpose

- Show the supported codegen command for current pkl-swift releases.
- Keep generated Swift models in lock-step with Pkl schemas.
- Prevent schema drift by making regeneration and diff checks explicit.

## When to Use

- Use when hand-written `Decodable` models are repeatedly edited after schema
  changes.
- Use when multiple services consume one shared schema package.
- Use when releases must prove generated code is up to date.

## Key Steps

- Keep one Pkl schema module as the source of truth.
- Generate Swift code into a dedicated `Generated/` directory.
- Put hand-written behavior in separate extension files.
- Enforce "generate then no-diff" in CI.

## Commands or Patterns

```bash
# Generate Swift code from schema
pkl run package://pkg.pkl-lang.org/pkl-swift/pkl.swift@0.7.2#/gen.pkl \
  pkl/AppConfig.pkl \
  -o Sources/MyApplication/Generated/

# CI guard: fail if generated files are stale
git diff --exit-code Sources/MyApplication/Generated
```

```swift
// Hand-written extension over generated model
import Foundation

extension ServiceConfig {
  var requestTimeout: TimeInterval {
    TimeInterval(timeoutSeconds)
  }
}
```

```pkl
// pkl/AppConfig.pkl
module AppConfig
host: String
port: UInt16
```

Pattern: never edit generated files directly; extend behavior in separate Swift
files.

## Failure Modes

- Deprecated command usage: `pkl-gen-swift` no longer available in newer
  releases.
- Generated files are manually edited and overwritten on next generation run.
- Schema changes merge without regeneration, causing runtime decode failures.
- Generated and hand-written files share one folder, hiding ownership
  boundaries.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/codegen.adoc
- /workspace/.tmp/pkl-swift/codegen

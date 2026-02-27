# Quickstart for Pkl Swift

## Purpose

- Provide the shortest path to prove end-to-end flow: schema -> generated Swift
  -> runtime load.
- Give a copy/paste baseline new team members can run locally in minutes.
- Ensure the same steps can be reused in CI smoke checks.

## When to Use

- Use when bootstrapping a new Swift executable package.
- Use when validating machine setup (`swift` + `pkl` + dependency resolution).
- Use when preparing a minimal repro for onboarding or bug reports.

## Key Steps

- Initialize a Swift executable and add `PklSwift` as a dependency.
- Create a schema module and generate Swift types with `@pkl.swift/gen.pkl`.
- Add one environment config module that amends the schema.
- Evaluate the generated type from Swift and assert one value in a smoke test.

## Commands or Patterns

```bash
swift package init --type executable --name MyApplication
cd MyApplication
```

```swift
// Package.swift (dependency fragment)
.package(url: "https://github.com/apple/pkl-swift", from: "0.7.0")
```

```bash
mkdir -p pkl/local Sources/MyApplication/Generated
pkl run package://pkg.pkl-lang.org/pkl-swift/pkl.swift@0.7.2#/gen.pkl \
  pkl/AppConfig.pkl \
  -o Sources/MyApplication/Generated/
```

```swift
// Sources/MyApplication/main.swift
import Foundation
import PklSwift

@main
struct Main {
  static func main() async throws {
    let config = try await AppConfig.loadFrom(source: .path("pkl/local/appConfig.pkl"))
    print("host=\(config.host), port=\(config.port)")
  }
}
```

```pkl
// pkl/AppConfig.pkl
module AppConfig
host: String
port: UInt16
```

```pkl
// pkl/local/appConfig.pkl
amends "../AppConfig.pkl"
host = "localhost"
port = 8080
```

```bash
swift run
```

## Failure Modes

- Running codegen with old `pkl-gen-swift` instead of `@pkl.swift/gen.pkl`.
- `pkl` CLI is missing from CI image, so generation/evaluation fails at runtime.
- Runtime path points to `config/...` while real files are under `pkl/...`.
- `AppConfig.pkl` changes but generated Swift file is not refreshed.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/quickstart.adoc
- /workspace/.tmp/pkl-swift/README.adoc

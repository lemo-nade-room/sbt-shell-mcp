# Version Notes and Compatibility

## Purpose

- Provide upgrade guidance between pkl-swift releases with minimal breakage.
- Keep compatibility decisions explicit across Swift, Pkl CLI, and generated
  code.
- Define a repeatable rollout process for production repositories.

## When to Use

- Use before bumping `PklSwift` or code generation tooling.
- Use when CI fails after dependency/toolchain updates.
- Use when coordinating upgrades across multiple services.

## Key Steps

- Record current versions (`PklSwift`, `pkl`, Swift toolchain) before changing
  anything.
- Read changelog entries between current and target versions.
- Upgrade in one branch, regenerate code, and run tests before merge.
- Roll out by environment with a defined rollback plan.

## Commands or Patterns

```bash
# Inspect current pinned versions
rg -n "pkl-swift|PklSwift" Package.swift Package.resolved
swift --version
pkl --version

# Update dependency intentionally
swift package update
pkl run package://pkg.pkl-lang.org/pkl-swift/pkl.swift@0.7.2#/gen.pkl \
  pkl/AppConfig.pkl \
  -o Sources/MyApplication/Generated/
swift test
```

```swift
// Compatibility guard: decode required new fields explicitly
struct ServiceConfig: Decodable {
  let endpoint: URL
  let timeoutSeconds: Int
  let apiVersion: String   // introduced in newer schema
}
```

```pkl
// Maintain backward-compatible defaults when possible
apiVersion = "v1"
```

Pattern: treat dependency bump + codegen refresh + schema/model adjustments as
one review unit.

## Failure Modes

- Deprecated tooling retained (for example `pkl-gen-swift`) after upgrading.
- Dependency bump merged without matching regeneration and compatibility checks.
- CI caches old `pkl`/Swift toolchains and hides local-only regressions.
- Changelog review is skipped, so behavioral changes surface in production.

## Source Anchors

- /workspace/.tmp/pkl-swift/docs/antora.yml
- /workspace/.tmp/pkl-swift/docs/modules/ROOT/pages/CHANGELOG.adoc

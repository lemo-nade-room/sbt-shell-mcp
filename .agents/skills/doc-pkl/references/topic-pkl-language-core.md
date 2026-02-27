# Core Language Concepts and Semantics

## Purpose

- Summarize core semantics needed for production-safe configs.
- Focus on objects, amendments, expressions, and effective values.
- Prevent semantic mistakes that look valid but evaluate incorrectly.

## When to Use

- You are designing reusable base modules.
- You need predictable override behavior across environments.
- You are reviewing semantic refactors for behavior regressions.

## Key Steps

- Define one base module with required fields.
- Derive values through expressions instead of duplication.
- Amend the base in environment modules and compare output.
- Verify refactors by evaluating before/after snapshots.

## Commands or Patterns

- Create base and amended modules:

```bash
mkdir -p core
cat > core/base.pkl <<'PKL'
name = "demo"
port = 8080
endpoint = "https://\(name).internal:\(port)"
PKL
cat > core/prod.pkl <<'PKL'
amends "base.pkl"
port = 80
PKL
```

- Compare effective output:

```bash
pkl eval -f json core/base.pkl
pkl eval -f json core/prod.pkl
```

- Inspect PCF for semantic debugging:

```bash
pkl eval -f pcf core/prod.pkl
```

## Failure Modes

- Assuming override order without checking evaluated output.
- Copying constants across modules instead of deriving once.
- Hiding required invariants behind broad nullable types.
- Refactoring expression logic without snapshot comparison.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/language-reference/pages/index.adoc
- /workspace/.tmp/pkl/docs/modules/introduction/pages/concepts.adoc

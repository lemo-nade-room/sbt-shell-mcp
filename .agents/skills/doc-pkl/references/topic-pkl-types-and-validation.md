# Type System and Validation Flow

## Purpose

- Enforce config contracts through types and constraints.
- Shift failures to evaluation time instead of runtime.
- Keep validation integrated with artifact generation.

## When to Use

- Multiple services depend on one shared config contract.
- You need strict required fields and value bounds.
- You are moving checks from app startup to CI config build.

## Key Steps

- Model required and optional fields deliberately.
- Add constraints for ranges, enums, and shape invariants.
- Keep a failing test fixture and a passing fixture.
- Generate artifacts only after evaluation/tests pass.

## Commands or Patterns

- Evaluate a typed module:

```bash
pkl eval schemas/service.pkl
```

- Run validation tests:

```bash
pkl test tests/
```

- Emit validated JSON artifact:

```bash
mkdir -p build
pkl eval -f json schemas/service.pkl > build/service.json
```

## Failure Modes

- Treating type declarations as comments instead of enforcement.
- Using permissive types that allow invalid runtime states.
- Depending only on application-side validation.
- Merging changes without `pkl eval`/`pkl test` in CI.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/language-reference/pages/index.adoc
- /workspace/.tmp/pkl/stdlib/base.pkl

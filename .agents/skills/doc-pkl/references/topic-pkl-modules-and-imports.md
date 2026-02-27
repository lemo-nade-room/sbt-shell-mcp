# Modules, Imports, and Composition

## Purpose

- Define maintainable composition patterns for multi-file config.
- Clarify import direction and ownership boundaries.
- Keep dependency graphs analyzable during refactors.

## When to Use

- Configuration has outgrown a single module.
- Teams share base modules across services/environments.
- You need to detect cycles or high fan-in/fan-out dependencies.

## Key Steps

- Separate base defaults, environment overlays, and entry modules.
- Keep imports directional: shared/base -> env/consumer.
- Analyze graph before and after structural edits.
- Evaluate deployable top-level modules, not only internals.

## Commands or Patterns

- Evaluate composed entrypoint:

```bash
pkl eval config/environments/prod.pkl
```

- Inspect import graph:

```bash
pkl analyze imports config/environments/prod.pkl
```

- Resolve modules from an explicit module path artifact:

```bash
pkl eval --module-path deps/modules.zip config/main.pkl
```

## Failure Modes

- Introducing cycles by blurring base vs environment ownership.
- Deep transitive imports that hide effective values.
- Copying full environment files instead of thin overlays.
- Refactoring imports without rerunning graph analysis.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/language-reference/pages/index.adoc
- /workspace/.tmp/pkl/stdlib/base.pkl

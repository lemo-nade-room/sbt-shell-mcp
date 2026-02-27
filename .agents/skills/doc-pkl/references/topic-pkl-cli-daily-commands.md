# Daily CLI Commands

## Purpose

- Define a compact command set for the daily edit/evaluate/test loop.
- Keep local development and CI commands aligned.
- Reduce handoff ambiguity by using explicit, copyable commands.

## When to Use

- You are iterating on modules every day.
- You need stable script commands for pre-commit or CI.
- You are debugging output format or import-related behavior.

## Key Steps

- Run `eval` after each functional edit.
- Use `test` for assertions.
- Apply `format` before review.
- Run import analysis after structural changes.

## Commands or Patterns

- Evaluate a module:

```bash
pkl eval config/main.pkl
```

- Render JSON artifact:

```bash
mkdir -p build
pkl eval -f json config/main.pkl > build/config.json
```

- Run tests:

```bash
pkl test tests/
```

- Format modules and tests:

```bash
pkl format config/ tests/
```

- Inspect import graph:

```bash
pkl analyze imports config/main.pkl
```

## Failure Modes

- Using different flags locally vs CI.
- Skipping `format`, causing noisy review diffs.
- Running tests only after large batches of edits.
- Refactoring imports without running `analyze imports`.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/pkl-cli/pages/index.adoc
- /workspace/.tmp/pkl/pkl-cli/src/main/kotlin/org/pkl/cli/commands/RootCommand.kt

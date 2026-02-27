# Essential Standard Library Modules

## Purpose

- Highlight high-value stdlib usage for real config pipelines.
- Replace ad-hoc helpers with documented, shared primitives.
- Keep migration decisions measurable through output diffs.

## When to Use

- Similar map/list/string normalization logic appears repeatedly.
- Teams want one consistent utility style across modules.
- You are reducing custom helper maintenance burden.

## Key Steps

- Identify repeated helper patterns in current modules.
- Replace one pattern at a time with stdlib usage.
- Compare before/after rendered outputs.
- Keep one runnable example per adopted module pattern.

## Commands or Patterns

- Evaluate stdlib-focused example:

```bash
pkl eval examples/stdlib/main.pkl
```

- Compare migration output safely:

```bash
pkl eval -f json examples/stdlib/before.pkl > /tmp/before.json
pkl eval -f json examples/stdlib/after.pkl > /tmp/after.json
diff -u /tmp/before.json /tmp/after.json
```

- Check evaluator-related settings behavior:

```bash
pkl eval examples/stdlib/settings-check.pkl
```

## Failure Modes

- Reimplementing existing stdlib behavior inconsistently.
- Migrating many helpers at once without snapshot checks.
- Depending on implicit defaults not documented for the team.
- Skipping before/after diffs and missing shape regressions.

## Source Anchors

- /workspace/.tmp/pkl/stdlib/base.pkl
- /workspace/.tmp/pkl/stdlib/EvaluatorSettings.pkl

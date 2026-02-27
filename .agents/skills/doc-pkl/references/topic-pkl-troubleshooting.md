# Troubleshooting Pkl Usage

## Purpose

- Provide a fast triage path for evaluation failures and output drift.
- Distinguish syntax/type issues from environment/reader issues.
- Improve reproducibility of bug reports and team handoff.

## When to Use

- `pkl eval` fails locally or in CI.
- Output changed after refactor, dependency update, or CLI update.
- Import/package/reader access errors block delivery.

## Key Steps

- Reproduce with the smallest failing module.
- Re-run with explicit project/root/input options.
- Check dependency resolution and import graph.
- Capture exact command and stderr/stdout for issue reports.

## Commands or Patterns

- Baseline reproduction:

```bash
pkl eval failing/module.pkl
```

- Force explicit boundaries:

```bash
pkl eval --project-dir . --root-dir "$PWD" failing/module.pkl
```

- Check project and import state:

```bash
pkl project resolve --project-dir .
pkl analyze imports failing/module.pkl
```

- Isolate reader permission issues:

```bash
pkl eval \
  --allowed-modules pkl:,file: \
  --allowed-resources env:,prop: \
  failing/module.pkl
```

## Failure Modes

- Debugging the largest entrypoint first.
- Leaving options implicit and masking environment differences.
- Skipping `project resolve` while investigating imports.
- Sharing incomplete repro steps teammates cannot execute.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/pkl-cli/pages/index.adoc
- /workspace/.tmp/pkl/docs/modules/language-reference/pages/index.adoc

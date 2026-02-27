# Projects and Package Workflows

## Purpose

- Standardize dependency resolution and packaging with `PklProject`.
- Keep CI and release workflows reproducible.
- Prevent dependency drift across developer environments.

## When to Use

- You publish or consume shared Pkl packages.
- CI must resolve dependencies from a clean environment.
- You need repeatable release automation for config packages.

## Key Steps

- Define dependencies and evaluator settings in `PklProject`.
- Run resolve before evaluation/packaging in CI.
- Build package artifacts as a release step.
- Validate package consumption from a separate consumer module.

## Commands or Patterns

- Resolve dependencies:

```bash
pkl project resolve --project-dir .
```

- Build package artifacts:

```bash
pkl project package --project-dir .
```

- Pre-fetch a package version explicitly:

```bash
pkl download-package package://example.com/my/pkg@1.2.3
```

- Evaluate with explicit project context:

```bash
pkl eval --project-dir . config/main.pkl
```

## Failure Modes

- Relying on implicit project discovery from the wrong directory.
- Packaging without a clean `project resolve` step.
- Using floating dependency versions without update policy.
- Publishing without consumer-side evaluation checks.

## Source Anchors

- /workspace/.tmp/pkl/stdlib/Project.pkl
- /workspace/.tmp/pkl/docs/modules/pkl-cli/partials/cli-project-options.adoc

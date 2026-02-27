# Version Policy and Drift Control

## Purpose

- Keep Pkl behavior stable across local, CI, and release runners.
- Define controlled upgrade and rollback workflow.
- Detect output drift caused by version mismatches early.

## When to Use

- Multiple teams consume generated artifacts.
- Long-lived branches require predictable toolchain behavior.
- Tooling updates need auditable, low-risk rollout.

## Key Steps

- Pin one baseline Pkl version in dev and CI.
- Gate CI with an explicit version check.
- Run golden-module output diff tests before upgrades.
- Keep previous binary/version path ready for rollback.

## Commands or Patterns

- Print installed version:

```bash
pkl --version
```

- Enforce expected major/minor line in CI:

```bash
pkl --version | grep -E 'Pkl 0\\.2[0-9]\\.'
```

- Generate golden snapshot for candidate version:

```bash
mkdir -p build
pkl eval -f json config/golden.pkl > build/golden.json
```

- Compare old vs new binary outputs:

```bash
old_pkl eval -f json config/golden.pkl > /tmp/old.json
new_pkl eval -f json config/golden.pkl > /tmp/new.json
diff -u /tmp/old.json /tmp/new.json
```

## Failure Modes

- Silent upgrades from package managers without verification.
- Version mismatch between developer machines and CI.
- Upgrading without golden-output regression checks.
- No rollback-ready binary when compatibility breaks.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/ROOT/partials/component-attributes.adoc
- /workspace/.tmp/pkl-lang.org/src/site-remote.yml

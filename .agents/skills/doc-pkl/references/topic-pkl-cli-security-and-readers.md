# CLI Security and Reader Controls

## Purpose

- Enforce least-privilege evaluation for modules and resources.
- Provide safe defaults for local and CI execution.
- Make filesystem, env/property, and network boundaries explicit.

## When to Use

- You evaluate untrusted or partially trusted modules.
- CI must avoid broad secret/file exposure.
- Locked-down environments require deterministic access control.

## Key Steps

- Start from restricted allowed schemes.
- Pin file access with `--root-dir`.
- Pass only required env vars/properties.
- Add timeout and proxy options only when network access is needed.

## Commands or Patterns

- Restrict readable module/resource schemes:

```bash
pkl eval \
  --allowed-modules pkl:,file: \
  --allowed-resources env:,prop: \
  config/main.pkl
```

- Constrain file reads to project root:

```bash
pkl eval --root-dir "$PWD" config/main.pkl
```

- Inject minimal external inputs:

```bash
pkl eval -e APP_ENV=prod -p region=us-east-1 config/main.pkl
```

- Bound networked evaluation time:

```bash
pkl eval --timeout 30 --http-proxy http://proxy.internal:8080 config/main.pkl
```

## Failure Modes

- Allowing more schemes than runtime requirements need.
- Omitting `--root-dir` in CI and reading unintended files.
- Passing full host environment instead of explicit allow-list values.
- Running remote reads without timeout safeguards.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/pkl-cli/partials/cli-common-options.adoc
- /workspace/.tmp/pkl/docs/modules/language-reference/pages/index.adoc

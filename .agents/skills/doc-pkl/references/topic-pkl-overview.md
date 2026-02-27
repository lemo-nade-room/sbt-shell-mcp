# Pkl Overview for Daily Use

## Purpose

- Explain what Pkl solves in daily configuration work.
- Show the shortest reliable loop from editing to generated artifact.
- Make default CLI entrypoints explicit for local and CI usage.

## When to Use

- You need type-checked, reproducible config output.
- You want one source module rendered to JSON/PCF for downstream tools.
- You need to catch config errors before application startup.

## Key Steps

- Confirm the CLI version first.
- Create one minimal module and evaluate it immediately.
- Generate a tracked artifact (for example JSON in `build/`).
- Add one schema/constraint check before scaling to more modules.

## Commands or Patterns

- Verify CLI availability:

```bash
pkl --version
```

- Create and evaluate a minimal module:

```bash
mkdir -p config build
cat > config/main.pkl <<'PKL'
name = "demo"
port = 8080
PKL
pkl eval config/main.pkl
```

- Generate deterministic JSON artifact:

```bash
pkl eval -f json config/main.pkl > build/config.json
```

- Explore expressions quickly:

```bash
pkl repl
```

## Failure Modes

- Skipping evaluation and treating Pkl as plain text templating.
- Mixing environment-specific values directly into shared base modules.
- Not producing an artifact, so CI and runtime behavior drift.
- Depending on implicit working directory/project discovery.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/ROOT/pages/index.adoc
- /workspace/.tmp/pkl/docs/modules/introduction/pages/index.adoc

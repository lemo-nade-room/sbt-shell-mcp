# Quickstart Path for New Pkl Users

## Purpose

- Provide a first-success path in a few commands.
- Build the habit of small edits followed by immediate evaluation.
- End with an artifact step that maps directly to CI usage.

## When to Use

- A new engineer needs hands-on onboarding.
- A repository is migrating from static YAML/JSON to Pkl.
- You want a repeatable internal training checklist.

## Key Steps

- Start with a single runnable module.
- Add one template-like base and one environment override.
- Compare rendered output between base and override.
- Write JSON output to `build/` as the handoff artifact.

## Commands or Patterns

- Create the base module and evaluate it:

```bash
mkdir -p quickstart build
cat > quickstart/app.pkl <<'PKL'
name = "demo"
port = 8080
PKL
pkl eval quickstart/app.pkl
```

- Add an override module and compare outputs:

```bash
cat > quickstart/prod.pkl <<'PKL'
amends "app.pkl"
port = 80
PKL
pkl eval -f json quickstart/app.pkl
pkl eval -f json quickstart/prod.pkl
```

- Emit CI-friendly artifact:

```bash
pkl eval -f json quickstart/prod.pkl > build/app.prod.json
```

## Failure Modes

- Starting with multi-module indirection before one file is stable.
- Making multiple edits without running `pkl eval` between steps.
- Defining many optional fields and no strict baseline.
- Omitting artifact generation, leaving pipeline integration unclear.

## Source Anchors

- /workspace/.tmp/pkl/docs/modules/language-tutorial/pages/01_basic_config.adoc
- /workspace/.tmp/pkl/docs/modules/language-tutorial/pages/02_filling_out_a_template.adoc

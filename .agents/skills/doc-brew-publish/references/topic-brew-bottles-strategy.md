# Bottle Strategy for Fast Install

## Purpose

- Optimize install speed and reliability through prebuilt bottles.
- Define when to build bottles versus allowing source builds.
- Ensure bottle metadata stays aligned with formula revisions.

## When to Use

- Your formula has non-trivial build time or complex dependencies.
- You support multiple macOS/Linux targets and need predictable installs.
- Release cadence requires automated bottle generation.

## Key Steps

- Build bottles only from the committed formula revision you will publish.
- Generate bottle JSON and merge bottle block immediately after build.
- Upload bottle artifacts to the release referenced by the formula.
- Reinstall on a clean host and confirm Homebrew pulls a bottle, not source.

## Commands or Patterns

- Build bottle artifacts:

```bash
FORMULA="yourorg/tap/mcp-server"

brew reinstall --build-bottle "$FORMULA"
brew bottle "$FORMULA"
ls -1 *.bottle.*
```

- Merge bottle metadata into formula:

```bash
brew bottle --merge --write --no-commit *.json
brew cat "$FORMULA"
```

- Confirm bottle usage during install:

```bash
brew uninstall --force "$FORMULA"
brew install --verbose "$FORMULA"
brew info "$FORMULA"
```

## Failure Modes

- Bottle built from dirty workspace does not match committed formula revision.
- Uploaded bottle filename/tag mismatch prevents auto-download.
- `cellar` or `sha256` entries are missing for one architecture tag.
- Users unknowingly build from source because bottle block was not merged.

## Source Anchors

- /workspace/.tmp/brew/docs/Bottles.md
- /workspace/.tmp/brew/docs/BrewTestBot-For-Maintainers.md

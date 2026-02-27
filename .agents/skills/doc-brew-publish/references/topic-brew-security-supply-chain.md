# Supply Chain and Security Notes

## Purpose

- Reduce tampering risk across source archives, bottles, and tap commits.
- Define practical integrity checks maintainers can run every release.
- Help users verify they installed expected artifacts.

## When to Use

- You are preparing a release process for public distribution.
- Security review asks for artifact provenance and checksum controls.
- Investigating suspicious checksum or binary behavior reports.

## Key Steps

- Use immutable release assets and record exact checksums in formula.
- Restrict tap write access and protect release branches/tags.
- Build bottles in CI with auditable logs and retained artifacts.
- Verify cached artifact hash and installed binary location during incident
  response.

## Commands or Patterns

- Integrity checks for maintainers:

```bash
FORMULA="yourorg/tap/mcp-server"

brew audit --strict "$FORMULA"
brew fetch --force "$FORMULA"
ARTIFACT="$(brew --cache "$FORMULA")"
shasum -a 256 "$ARTIFACT"
```

- Inspect formula and source provenance:

```bash
brew cat "$FORMULA"
brew info --json=v2 "$FORMULA" | jq '.formulae[0] | {name, versions, urls, bottle}'
```

- Verify installed binary origin:

```bash
BIN="$(command -v mcp-server)"
brew list --verbose "$FORMULA"
echo "$BIN"
shasum -a 256 "$BIN"
```

## Failure Modes

- Release artifact replaced in place after formula merge.
- Tap permissions allow unreviewed force-push on formula history.
- Local cache masks remote tampering if maintainers skip `brew fetch --force`.
- Users execute a binary from outside Homebrew prefix.

## Source Anchors

- /workspace/.tmp/brew/docs/How-to-Create-and-Maintain-a-Tap.md
- /workspace/.tmp/brew/docs/Bottles.md

# Conformance Boundary and Known Gaps

## Purpose

- Define what is covered by official conformance checks and what is not.
- Provide concrete commands to run conformance from this repository.
- Establish deployment gates around expected failures.

## When to Use

- Before release or SDK upgrade.
- When triaging interoperability issues with third-party MCP clients.
- When updating `conformance-baseline.yml`.

## Key Steps

- Build both executables required by the script.
- Verify Node.js and npm are available in CI before running the script.
- Run conformance in `client`, `server`, and `both` modes as needed.
- Review baseline expected failures and keep them minimal.
- Track deviations by test ID and link to issue/owner.
- Deployment checks:
  - No new unexpected failures vs current baseline.
  - Baseline entries have explicit rationale and follow-up owner.
  - Server conformance endpoint is healthy before test start.

## Commands or Patterns

```bash
cd /workspace/.tmp/swift-sdk

# Toolchain precheck used by the conformance harness
node --version
npm --version

# Full run
./scripts/run-conformance.sh --mode both --baseline conformance-baseline.yml

# Isolated run
./scripts/run-conformance.sh --mode server
./scripts/run-conformance.sh --mode client
```

```bash
# Manual build if debugging script behavior
swift build --product mcp-everything-client
swift build --product mcp-everything-server
```

## Failure Modes

- Treating baseline as permanent debt and never reducing it.
- Running only client or only server suite before release.
- Forgetting to verify the server URL (`http://localhost:3001/mcp`) in CI
  network topology.
- Comparing results across environments with different Node/npm toolchains.

## Source Anchors

- /workspace/.tmp/swift-sdk/conformance-baseline.yml
- /workspace/.tmp/swift-sdk/scripts/run-conformance.sh

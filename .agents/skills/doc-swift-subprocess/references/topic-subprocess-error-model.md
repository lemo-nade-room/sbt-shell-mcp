# Error Model

## Purpose

Define clear error categories so callers can distinguish launch problems,
runtime failures, and cancellation outcomes.

## When to Use

Use this when building a subprocess wrapper consumed by higher-level
orchestration or UI layers.

## Key Steps

1. Separate errors by stage: preflight, spawn, I/O, wait, timeout, cancellation.
2. Include command metadata (executable, args, cwd) in error context.
3. Preserve exit code/signal and stderr tail for diagnosis.
4. Provide retry guidance only for transient categories.
5. Keep user-facing messages concise and structured.

## Commands or Patterns

- Suggested categories:
  - `invalidConfiguration(reason)`
  - `executableNotFound`
  - `spawnFailed(errno)`
  - `ioReadFailed(stream, underlying)`
  - `nonZeroExit(code, stderrTail)`
  - `terminatedBySignal(signal)`
  - `timedOut(duration)`
  - `cancelled`
- Reporting pattern:
  - Return typed error plus context object:
  - `command`, `args`, `cwd`, `envDiffKeys`, `pid`, `durationMs`, `stderrTail`.
- Recovery mapping:
  - Retry on transient spawn/resource errors.
  - Do not retry deterministic failures (`invalidConfiguration`, missing binary,
    bad args).
- Log line example:
  - `subprocess.exit category=nonZeroExit code=1 pid=12345 durationMs=8420`

## Failure Modes

- Collapsing all failures into generic "command failed".
- Dropping stderr context and making triage slow.
- Mislabeling timeout as cancellation or vice versa.
- Treating expected non-zero exits as transport exceptions.

## Source Anchors

- Foundation/Swift error propagation patterns.
- POSIX exit status and signal termination conventions.

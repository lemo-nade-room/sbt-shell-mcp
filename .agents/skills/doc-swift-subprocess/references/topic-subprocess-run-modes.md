# Run Modes and API Selection

## Purpose

Choose the simplest subprocess mode that matches runtime needs without
over-engineering.

## When to Use

Use this when deciding between synchronous capture, async capture, and
long-lived streaming process management.

## Key Steps

1. Classify command as one-shot or service-like.
2. Decide output strategy: full capture vs incremental stream.
3. Define cancellation/timeout guarantees before implementation.
4. Implement minimal mode first, then expand only if needed.

## Commands or Patterns

- Mode A: one-shot capture
  - Use for short commands where full stdout/stderr fits memory.
  - Pattern: `run -> wait -> collect output -> return`.
  - Example: `["/usr/bin/env", "swift", "--version"]`
- Mode B: async capture with timeout
  - Use for medium commands that may stall.
  - Pattern:
    `start -> await completion with timeout -> escalate kill if needed`.
  - Example: `["/usr/bin/env", "swift", "test", "--parallel"]` with `120s`
    timeout
- Mode C: long-lived streaming
  - Use for daemons, watch tasks, REPL-like tools.
  - Pattern: `start -> stream events -> health monitor -> controlled shutdown`.
  - Example: `["/usr/bin/env", "sbt"]` in a managed session
- Selection checklist:
  - If output can exceed memory, avoid Mode A.
  - If command must survive reconnects, use Mode C.

## Failure Modes

- Using full capture for huge output and exhausting memory.
- Using long-lived orchestration for simple one-shot commands.
- Missing explicit shutdown contract in service-like mode.
- Returning non-zero exit as launch failure instead of process result.

## Source Anchors

- Swift async/await execution patterns.
- Foundation Process launch and termination behavior.

# I O Piping Patterns

## Purpose

Provide safe stdout/stderr piping patterns that avoid blocking and preserve
logs.

## When to Use

Use this for tools with meaningful incremental output or high-volume logs.

## Key Steps

1. Configure stdout and stderr pipes before process start.
2. Read both streams concurrently.
3. Stream lines/events to logger while optionally buffering summary output.
4. Bound memory growth (for example, keep only the last N KB per stream).
5. Close stdin explicitly when no input is needed.

## Commands or Patterns

- Non-blocking read pattern:
  - Two concurrent readers: one for stdout, one for stderr.
  - Merge events with source tags and monotonic timestamps.
- Hybrid capture pattern:
  - Stream live logs to UI/console.
  - Keep last `N` KB for error reporting.
- Input pattern:
  - For non-interactive child, close stdin right after `start()`.
  - For interactive child, write framed input and flush.
- External reproducibility checks:
  - `stdbuf -oL -eL <tool> ...` (line-buffering for diagnostics)
  - `<tool> ... 2>stderr.log 1>stdout.log`

## Failure Modes

- Deadlock when one pipe fills and is never drained.
- Unbounded in-memory buffering causing OOM on noisy tools.
- Output interleaving assumptions broken when ordering matters across streams.
- Child waits forever for stdin EOF because stdin stays open.

## Source Anchors

- Foundation pipe APIs and file-handle readability patterns.
- Standard POSIX pipe buffering behavior.

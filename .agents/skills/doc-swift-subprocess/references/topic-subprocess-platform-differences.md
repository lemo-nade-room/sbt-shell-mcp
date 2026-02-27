# Platform Differences

## Purpose

Capture Linux/macOS subprocess differences that affect signals, process groups,
paths, and shell behavior.

## When to Use

Use this when the same Swift subprocess code must run in CI, containers, and
developer laptops.

## Key Steps

1. Normalize executable discovery strategy (`/usr/bin/env` vs absolute path).
2. Explicitly set environment variables required by the toolchain (`PATH`,
   `HOME`, `LANG`).
3. Treat signal handling and process-group semantics as Unix-specific behavior
   to verify.
4. Avoid shell assumptions (`bash -lc`) unless shell parsing is required.
5. Run the same smoke tests on macOS and Linux in CI.

## Commands or Patterns

- Executable resolution:
  - Portable: `"/usr/bin/env", "swift", "--version"`.
  - Deterministic: `"/usr/bin/swift", "--version"` (path verified at startup).
- Signal patterns (Unix-like):
  - Graceful: `SIGTERM`
  - Interrupt-like: `SIGINT`
  - Force: `SIGKILL`
- Process tree termination pattern:
  - Start the child in its own process group when supported.
  - Signal the process group (`kill(-pgid, SIGTERM)`) to avoid orphan
    grandchildren.
- Shell pattern:
  - Avoid `bash -lc 'tool | grep ...'` unless shell syntax is truly required.
  - Prefer direct exec with explicit args.
- CI parity checks:
  - `uname -s`
  - `command -v swift`
  - `env | sort`

## Failure Modes

- Assuming GUI app `PATH` matches interactive shell `PATH`.
- Sending a signal only to parent PID while helpers continue running.
- Depending on `/bin/bash` in slim container images where it is absent.
- Passing shell operators (`&&`, `|`, `>`) as direct exec arguments.

## Source Anchors

- POSIX signals and process groups.
- Foundation Process behavior on Darwin and Linux.

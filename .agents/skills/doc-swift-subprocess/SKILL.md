---
name: doc-swift-subprocess
description: Usage-first documentation for running and controlling short-lived and long-lived processes with Swift Subprocess, including I/O piping, lifecycle control, cancellation, and platform differences. Use when process orchestration is part of runtime behavior.
---

# Doc Swift Subprocess

Use this skill for practical process execution and lifecycle control in Swift.

## INDEX

- Overview: `references/topic-subprocess-overview.md`
- Run modes: `references/topic-subprocess-run-modes.md`
- I/O piping: `references/topic-subprocess-io-piping.md`
- Long-lived lifecycle: `references/topic-subprocess-long-lived-lifecycle.md`
- Timeout/cancellation: `references/topic-subprocess-timeout-cancellation.md`
- Teardown strategy: `references/topic-subprocess-teardown-strategy.md`
- Platform differences: `references/topic-subprocess-platform-differences.md`
- Error model: `references/topic-subprocess-error-model.md`
- sbt/tmux integration pattern:
  `references/topic-subprocess-sbt-tmux-integration-pattern.md`
- Troubleshooting: `references/topic-subprocess-troubleshooting.md`

## Workflow

1. Select run mode by process lifetime and output volume.
2. Wire stdin/stdout/stderr safely.
3. Define teardown sequence and cancellation behavior.
4. Add platform-specific notes and production troubleshooting.

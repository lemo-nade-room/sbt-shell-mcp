---
name: doc-sbt
description: Usage-first documentation for operating persistent sbt runtimes with tmux and command dispatch to avoid repeated cold starts and dependency downloads. Use when you need reliable daily sbt execution loops.
---

# Doc Sbt

Use this skill to document and operate persistent sbt workflows.

## INDEX

- Problem and goals: `references/topic-sbt-problem-and-goals.md`
- Runtime model: `references/topic-sbt-persistent-runtime-model.md`
- tmux contract: `references/topic-sbt-tmux-session-contract.md`
- Command dispatch: `references/topic-sbt-command-dispatch-pattern.md`
- Interactive vs batch: `references/topic-sbt-interactive-vs-batch.md`
- Cache and warmup: `references/topic-sbt-cache-and-warmup.md`
- Recovery playbook: `references/topic-sbt-recovery-playbook.md`
- Security notes: `references/topic-sbt-security-local-runtime.md`
- Logs and observability: `references/topic-sbt-observability-and-logs.md`
- Acceptance checklist: `references/topic-sbt-acceptance-checklist.md`

## Workflow

1. Establish tmux session contract.
2. Start persistent sbt process.
3. Dispatch commands and parse outputs deterministically.
4. Apply recovery playbook for stale sessions or broken pipes.

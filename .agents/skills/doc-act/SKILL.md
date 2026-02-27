---
name: doc-act
description: Usage-first documentation for running GitHub Actions locally
  with act, including event/job selection, runner image mapping, secrets,
  and troubleshooting.
---

# Doc Act

Use this skill to document and operate local GitHub Actions runs with `act`.

## INDEX

- Overview and goals: `references/topic-act-overview-and-goals.md`
- Event and job selection: `references/topic-act-event-and-job-selection.md`
- Runner image mapping: `references/topic-act-runner-image-mapping.md`
- Config files and precedence:
  `references/topic-act-config-files-and-precedence.md`
- Secrets, vars, env, and inputs:
  `references/topic-act-secrets-vars-env-inputs.md`
- Validation and dry-run: `references/topic-act-validation-and-dryrun.md`
- Debug loop and troubleshooting:
  `references/topic-act-debug-loop-and-troubleshooting.md`

## Workflow

1. List workflows/jobs and choose event or job scope.
2. Set runner image mapping and config (`.actrc`) for reproducibility.
3. Inject secrets/vars/env safely and run targeted jobs.
4. Use validate/dry-run/log flags before pushing workflow changes.

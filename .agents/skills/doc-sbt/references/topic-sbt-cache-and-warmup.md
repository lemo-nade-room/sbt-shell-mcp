# Cache and Warmup Strategy

## Purpose

- Define a repeatable warmup sequence that primes sbt, Scala compiler, and
  dependency caches.
- Reduce first-task latency after machine reboot or session recreation.
- Add checks that confirm caches are effective, not just present.

## When to Use

- Use at the start of development day or after clearing local caches.
- Use when switching large branches with major dependency graph changes.
- Use when flaky timings suggest cache invalidation or classpath churn.

## Key Steps

- Start persistent sbt session in `tmux` and wait for prompt readiness.
- Run a deterministic warmup chain: `reload`, `update`, `compile`,
  `test:compile`.
- Trigger one representative test target to warm test framework classes.
- Verify the second run is faster and still error-free.

## Commands or Patterns

- Setup:
  - `SESSION=sbt-main; WORKDIR=$PWD`
- Start and warm:
  - `tmux has-session -t "$SESSION" 2>/dev/null || \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
  - `tmux send-keys -t "$SESSION" 'reload; update; compile; test:compile' C-m`
- Representative test warmup:
  - `tmux send-keys -t "$SESSION" 'testOnly com.example.SmokeSpec' C-m`
- Effectiveness checks:
  - `tmux send-keys -t "$SESSION" 'compile; compile' C-m`
  - `tmux capture-pane -t "$SESSION" -p | tail -n 200 | rg 'Total time|\[success\]|\[error\]'`
- Filesystem sanity:
  - `test -d ~/.ivy2/cache`
  - `test -d ~/.cache/coursier`

## Failure Modes

- Warmup omits `update`, so first dependency-resolving task still stalls later.
- Warmup runs before build reload, priming stale project state.
- Session restart discards warm JVM but tooling assumes warm state.
- Cache directories exist but contain corrupted artifacts causing repeated
  retries.

## Source Anchors

- /workspace/.tmp/sbt/README.md
- /workspace/.tmp/sbt/contributing-docs/99_hints.md

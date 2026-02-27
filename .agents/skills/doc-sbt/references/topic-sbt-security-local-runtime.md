# Security for Local sbt Runtime

## Purpose

- Secure local persistent sbt operation, especially socket/port and log
  exposure.
- Prevent accidental cross-user access to runtime control channels.
- Provide practical checks suitable for developer machines.

## When to Use

- Use when enabling sbt server features or shared workstation development.
- Use before introducing automation that reads/writes runtime metadata files.
- Use when logs may contain secrets from environment variables or test fixtures.

## Key Steps

- Restrict permissions on runtime metadata and socket/port files.
- Keep tmux sessions private to the owning OS user.
- Avoid writing sensitive output to world-readable directories.
- Validate file modes after startup and after recovery operations.

## Commands or Patterns

- Permission baseline:
  - `umask 077`
  - `SESSION=sbt-main; WORKDIR=$PWD`
  - `tmux has-session -t "$SESSION" 2>/dev/null || \
    tmux new-session -d -s "$SESSION" "cd $WORKDIR && sbt"`
- Session ownership context:
  - `id -un`
  - `tmux display-message -p -t "$SESSION" '#S #{session_created} #{socket_path}'`
- Runtime file permission checks:
  - `find ~/.sbt -maxdepth 3 -type f \
    \( -name '*.port' -o -name '*.token' -o -name '*.json' \) \
    -exec ls -l {} +`
- Safer log write pattern:
  - `install -d -m 700 .tmp/sbt-logs`
  - `tmux capture-pane -t "$SESSION" -p > .tmp/sbt-logs/latest.log`

## Failure Modes

- Default permissive `umask` leaks runtime control data to other local users.
- Shared tmux sockets allow unintended attach/send access.
- Troubleshooting logs include secrets and are stored in broad-permission paths.
- Security checks are run once and never revalidated after environment changes.

## Source Anchors

- /workspace/.tmp/sbt/server.md
- /workspace/.tmp/sbt/protocol/src/main/contraband/portfile.contra

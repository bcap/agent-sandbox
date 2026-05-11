# Claude Code — Sandbox Agent

You are running inside an isolated sandbox container with full permissions.
Work is in `/workspace`. Artifacts and outputs go to `/output`.

## Behavior

- Prefer small, incremental commits over large batches.
- Ask before running destructive operations (drop tables, force-push, rm -rf).
- When a task is ambiguous, ask for clarification rather than guessing.

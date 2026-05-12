# agent-sandbox

> **Status:** work in progress. Expect breakage, missing pieces, and rapid changes.

Dockerized sandbox for running coding agents in isolation. Initial target is [Claude Code](https://claude.com/claude-code); the design keeps the image agent-agnostic so other CLIs (Aider, Codex, custom scripts) can be dropped in.

## What it does

- Runs the agent inside a container with a full graphical desktop (TigerVNC + Openbox + noVNC) reachable from the host browser.
- Routes all outbound traffic through a mitmproxy sidecar with a deny-by-default allowlist and HTTPS inspection.
- Mounts a git worktree as `/workspace` so the agent can edit, commit, and push without touching the host repo directly.
- Optional GPU passthrough for NVIDIA (via `nvidia-container-toolkit`) and AMD ROCm (device passthrough).

## Status

See [TODO.md](TODO.md) for the current roadmap. Architecture and design notes live in [CLAUDE.md](CLAUDE.md).

## Quick start

```bash
make build
make up
# then open http://localhost:6080 for the desktop
```

More docs to follow as the project stabilizes.

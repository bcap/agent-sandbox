# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Goal

Dockerized AI agent sandbox: run agents (initially Claude Code) in a fully isolated, graphical container with controlled external IO via a proxy sidecar. Agents get full permissions inside the box; everything outside is gated. GPU access (NVIDIA or AMD ROCm) is a first-class goal so agents can run ML workloads.

## Pending Tasks

Pending tasks are tracked and controlled in [[TODO.md]]

## Architecture

Two containers managed via docker-compose:

### `sandbox` container
- Ubuntu (lightest with GUI support)
- Claude Code installed via `npm install -g`
- Graphical stack: TigerVNC server (Xtigervnc) → Openbox (WM) → noVNC (browser VNC at `:6080`)
- Chromium for browser automation (`claude --chrome`)
- No direct internet — all traffic routed through `proxy` container
- HTTPS inspection: mitmproxy CA cert injected into Ubuntu trust store + `NODE_EXTRA_CA_CERTS`

### `proxy` container
- mitmproxy in transparent mode (HTTP + HTTPS MITM)
- DNS interception: all DNS queries from sandbox redirected here
- mitmweb UI exposed to host (interactive allow/deny per request)
- Default policy: **deny-all allowlist** (api.anthropic.com always permitted)
- Has internet access; sandbox does not

### Networking
- Dedicated Docker network (`sandbox-net`): sandbox → proxy only
- Proxy is the default gateway for sandbox
- Testing mode: compose profile that bypasses proxy (sandbox gets direct internet) — transparent to sandbox container itself (no code changes needed, just network config)

### Bind mounts (host → container)
| Host path | Container path | Mode | Purpose |
|-----------|---------------|------|---------|
| `./data/claude` | `~/.claude` | rw | Claude Code state, transcripts, learned lessons |
| `./data/ssh` | `~/.ssh` | ro | SSH keys for git ops |
| `./data/gitconfig` | `~/.gitconfig` | ro | Git identity |
| `./workspace` | `/workspace` | rw | Active project (git worktree) |
| `./data/output` | `/output` | rw | Artifacts, token usage logs, exports |

### Git / workspace flow
- Host-side launcher creates a git worktree before starting the container
- Worktree is bind-mounted as `/workspace`
- Agent commits and pushes branches from inside the container
- Container is ephemeral; persistent state lives in bind mounts only

### Entrypoint boot sequence
Xtigervnc → Openbox → feh (background) → noVNC (websockify) → kitty

### Key env vars (sandbox)
| Var | Default | Purpose |
|-----|---------|---------|
| `DISPLAY` | `:1` | X display used by all processes |
| `RESOLUTION` | `2560x1440` | TigerVNC screen geometry (WxH, depth appended internally). Override via `.env` at repo root (interpolated by compose). |
| `VNC_PORT` | `5900` | TigerVNC listen port |
| `NOVNC_PORT` | `6080` | noVNC websockify port |

### GPU access
Optional compose overrides — select based on host:
- **NVIDIA** (`docker-compose.nvidia.yml`): `deploy.resources.reservations.devices` with `driver: nvidia`. Requires `nvidia-container-toolkit` on host.
- **AMD ROCm** (`docker-compose.rocm.yml`): device passthrough for `/dev/kfd` + `/dev/dri`, adds container user to `video`/`render` groups. No special runtime needed.

### Orchestration
Single agent per container. docker-compose for now; evolve to an API (launcher service) that spins containers on demand.

## Key Design Decisions

- **Agent extensibility**: Claude Code first, but image must not hard-code Claude Code assumptions. Other agents (Aider, Codex CLI, custom scripts) should be addable without redesign.
- **Proxy placement**: sidecar, not in-container — maintains separation of blast radius.
- **HTTPS inspection**: mitmproxy MITM with CA injection. Fall back to accept/deny-only if cert pinning becomes a blocker for specific clients.
- **Interactive approval**: mitmweb UI for real-time request inspection; graduate to scripted rules as policy matures.
- **VNC access**: x11vnc (server) + noVNC (browser frontend at `:6080`). Standard VNC port also exposed for native clients.
- **Resolution**: configurable per launch, defaulted to `2560x1440`.
- **Secrets**: injected via env vars at runtime. No secrets baked into image.
- **GPU**: compose override per host type (NVIDIA/ROCm). Base image stays `ubuntu:24.04` — no CUDA baked in; driver libs are injected at runtime by the host toolkit or via device passthrough.

## Planned Directory Structure

```
.
├── docker-compose.yml          # default (with proxy)
├── docker-compose.test.yml     # override for direct network (no proxy)
├── docker-compose.nvidia.yml   # override for NVIDIA GPU (requires nvidia-container-toolkit)
├── docker-compose.rocm.yml     # override for AMD ROCm (device passthrough)
├── sandbox/
│   ├── Dockerfile
│   ├── entrypoint.sh           # Xtigervnc → Openbox → feh → noVNC → kitty
│   └── ca-install.sh           # inject mitmproxy CA into trust store
├── proxy/
│   ├── Dockerfile
│   ├── config/
│   │   └── mitmproxy-rules.py  # default deny + allowlist addon
│   └── entrypoint.sh
├── launcher.sh                 # host-side: creates worktree, then docker compose up
└── data/                       # gitignored; bind mount root
    ├── claude/
    ├── ssh/
    └── output/
```

## Running

```bash
# Build image
make build

# Start with proxy (default)
make up

# Stop
make down

# Start without proxy (testing)
docker compose -f docker-compose.yml -f docker-compose.test.yml up

# With NVIDIA GPU (enceladus)
docker compose -f docker-compose.yml -f docker-compose.nvidia.yml up

# With AMD ROCm (hyperion)
docker compose -f docker-compose.yml -f docker-compose.rocm.yml up

# Access desktop
open http://localhost:6080   # noVNC in browser
# or connect VNC client to localhost:5900
```

## Development Notes

- mitmproxy addon script (`proxy/config/mitmproxy-rules.py`) controls allow/deny logic — this is the primary policy surface.
- New agent support: add to `sandbox/Dockerfile`, keep entrypoint generic (don't hardcode `claude` invocation in image layers).
- Compose test profile should only swap network config — sandbox container definition stays identical.
- **TigerVNC server**: replaces both Xvfb and x11vnc — single process creates the virtual X display and serves VNC. Supports QEMU Extended Key Event RFB extension, which fixes special key (e.g. `~`) input through noVNC. Run with `-SecurityTypes None -AlwaysShared`. Readiness check still uses `xdpyinfo` from `x11-utils`.
- **Openbox menu**: default config includes `/var/lib/openbox/debian-menu.xml` (generated by the `menu` package). For a minimal setup, ship a static `/etc/xdg/openbox/menu.xml` instead — no extra packages needed.
- **kitty + TigerVNC**: kitty requires OpenGL; `libgl1-mesa-dri` provides llvmpipe software fallback. Launched with `LIBGL_ALWAYS_SOFTWARE=1` so it works without GPU. Config at `~/.config/kitty/kitty.conf` (user-level so interactive `kitty` invocations pick it up too). Started with `-d ~ --start-as=maximized` so the agent sees a clean shell at `$HOME`.
- **Desktop background**: rendered at build time from `sandbox/motd.txt` via a multi-stage builder (ImageMagick + DejaVu font) so runtime image stays lean. Final image only needs `feh` to display `/etc/bg.png`. Update the motd by editing `motd.txt` and rebuilding.
- **Chrome first-run dialogs**: suppressed via system-wide managed policy at `/etc/opt/chrome/policies/managed/policy.json` (`sandbox/chrome-policy.json`). Applies regardless of launch path (menu, `claude --chrome`, CLI).
- **Chrome sandbox / seccomp**: Docker's default seccomp profile blocks `clone`/`clone3`/`setns`/`unshare` without `CAP_SYS_ADMIN`, which prevents Chrome's user-namespace sandbox from starting (`Failed to move to new namespace`). `sandbox/seccomp.json` is a fork of Moby's default with those four syscalls unconditionally allowed; wired via `security_opt: seccomp=...` in `docker-compose.yml`. The profile applies to the **entire container**, not just Chrome — every process gets the relaxed filter. Re-sync periodically with upstream `github.com/moby/profiles/seccomp/default.json`. Trade-off discussion (proxy placement) lives in the rule's `comment` field in `seccomp.json`.
- **NVIDIA GPU access**: `nvidia-smi` is injected into the container by `nvidia-container-toolkit` (CDI); no NVIDIA packages needed in the Dockerfile. Validated on enceladus (RTX 4070 Ti SUPER, driver 595.58, CUDA 13.2).
- **AMD ROCm access**: device passthrough (`/dev/kfd`, `/dev/dri`) is sufficient; no host toolkit needed. The render group GID varies per host (992 on hyperion); `entrypoint.sh` aligns the container's render GID to the device GID at startup via `groupmod`. Validated on hyperion (Radeon 8060S integrated).
- **Non-root agent user**: all services run as `agent` (uid 1001). `entrypoint.sh` runs as root to do GID alignment, then `exec gosu agent /entrypoint-agent.sh`. `gosu` is required (not `su`/`sudo`) for clean signal handling — it execs the target process rather than forking.
- **Entrypoint reaping**: `entrypoint.sh` backgrounds the long-running services (Xtigervnc, openbox, websockify, kitty) and ends with `wait`, not `exec sleep infinity`. The bash process must stay alive as the children's parent so it reaps SIGCHLD; an `exec`'d sleep would inherit them without ever calling `wait()`, leaving zombies that tini can't clean up (they aren't orphans).
- **Running a single command in sandbox**: the entrypoint runs the full GUI stack; use `--entrypoint bash sandbox -c '...'` to bypass it. Note: this skips GID alignment — use the real entrypoint + `docker exec` for GPU tests.

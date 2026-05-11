# TODO

## 1. Sandbox container (no proxy)

- [x] **1a. Base GUI** — Ubuntu 24.04 + Xvfb + Openbox + x11vnc + xterm + entrypoint; validate VNC client connects and sees desktop
- [x] **1b. noVNC** — add websockify + noVNC; validate browser at `:6080` shows desktop
- [x] **1c. Chromium** — install Chromium; validate browser opens in VNC session
- [x] **1d. Node + Claude Code** — install Node + `@anthropic-ai/claude-code` + xterm autolaunch; validate `claude` runs in terminal over VNC
- [x] **1e. GPU access** — validate NVIDIA via `docker-compose.nvidia.yml` (`nvidia-smi` inside container); validate AMD ROCm via `docker-compose.rocm.yml` (`/dev/kfd` accessible, `rocm-smi` or equivalent)
- [x] **1f. Openbox desktop menu** — static right-click menu exposing Terminal and Google Chrome; no `menu` package dependency
- [x] **1g. Claude Code pre-configuration** — inject auth and any required settings before container starts; credentials via env vars (not baked into image)
- [ ] **1h. Chrome pre-configuration** — Claude Code extension pre-installed; first-run dialogs suppressed (default browser prompt, welcome page)

## 2. Proxy sidecar

- [ ] mitmproxy container in transparent mode + DNS interception
- [ ] docker-compose networking: sandbox default gateway = proxy, proxy has internet
- [ ] mitmweb UI exposed to host
- [ ] Default deny-all + allowlist (api.anthropic.com)
- [ ] Validate: mitmweb shows traffic, deny/allow works

## 3. HTTPS inspection (CA injection)

- [ ] Inject mitmproxy CA into Ubuntu trust store
- [ ] Set `NODE_EXTRA_CA_CERTS` in sandbox
- [ ] Validate: Claude Code reaches api.anthropic.com through proxy without TLS errors

## 4. Launcher script

- [ ] `launcher.sh` — creates git worktree, sets up bind mounts, runs `docker compose up`
- [ ] Wire full bind mount set (`~/.claude`, `~/.ssh`, `~/.gitconfig`, `/workspace`, `/output`)
- [ ] Validate: end-to-end flow with a real repo

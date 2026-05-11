#!/bin/bash
set -e

RESOLUTION="${RESOLUTION:-1920x1080}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"

# Align render group GID with host ROCm device so agent can access /dev/kfd
if [ -e /dev/kfd ]; then
    HOST_GID=$(stat -c %g /dev/kfd)
    CUR_GID=$(getent group render | cut -d: -f3)
    if [ "$HOST_GID" != "$CUR_GID" ]; then
        sudo groupmod -g "$HOST_GID" render
    fi
fi

# Bootstrap Claude Code config from defaults if not already present
mkdir -p "$HOME/.claude"
[ ! -f "$HOME/.claude/CLAUDE.md" ]     && cp /etc/claude-defaults/CLAUDE.md     "$HOME/.claude/CLAUDE.md"
[ ! -f "$HOME/.claude/settings.json" ] && cp /etc/claude-defaults/settings.json  "$HOME/.claude/settings.json"
[ ! -f "$HOME/.claude.json" ]          && cp /etc/claude-defaults/dot-claude.json "$HOME/.claude.json"

# Auth: OAuth credentials take precedence over API key
# ANTHROPIC_API_KEY is read natively by Claude Code from env — no extra handling needed
if [ -n "$CLAUDE_CREDENTIALS" ]; then
    echo "$CLAUDE_CREDENTIALS" > "$HOME/.claude/.credentials.json"
    chmod 600 "$HOME/.claude/.credentials.json"
fi

# Start TigerVNC server (X display + VNC in one process)
Xtigervnc "${DISPLAY}" -rfbport "${VNC_PORT}" -SecurityTypes None -AlwaysShared -geometry "${RESOLUTION}" -depth 24 &

# Wait for display to be ready
until xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; do
    sleep 0.1
done

# Start window manager
openbox &

# Start noVNC (websockify)
websockify --web /usr/share/novnc/ "${NOVNC_PORT}" "localhost:${VNC_PORT}" &

# Launch terminal with claude; fall back to bash if claude exits
LIBGL_ALWAYS_SOFTWARE=1 kitty --config /etc/kitty/kitty.conf bash -c "claude || exec bash" &

exec sleep infinity

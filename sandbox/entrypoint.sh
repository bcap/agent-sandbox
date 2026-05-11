#!/bin/bash
set -e

RESOLUTION="${RESOLUTION:-2560x1440}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"

setup() {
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
    [ ! -f "$HOME/.claude/CLAUDE.md" ]     && cp /etc/claude-defaults/CLAUDE.md       "$HOME/.claude/CLAUDE.md"
    [ ! -f "$HOME/.claude/settings.json" ] && cp /etc/claude-defaults/settings.json   "$HOME/.claude/settings.json"
    [ ! -f "$HOME/.claude.json" ]          && cp /etc/claude-defaults/dot-claude.json "$HOME/.claude.json"

    # Auth: OAuth credentials take precedence over API key
    # ANTHROPIC_API_KEY is read natively by Claude Code from env — no extra handling needed
    if [ -n "$CLAUDE_CREDENTIALS" ]; then
        echo "$CLAUDE_CREDENTIALS" > "$HOME/.claude/.credentials.json"
        chmod 600 "$HOME/.claude/.credentials.json"
    fi
}

# Headless: `prompt [claude flags...] <text-or-@file>` — run claude -p in /workspace, exit.
# Prompt is the last arg; everything before is forwarded to `claude -p`.
headless() {
    if [ $# -eq 0 ]; then
        echo "usage: prompt [claude flags...] <text-or-@file>" >&2
        exit 2
    fi
    ARGS=("$@")
    LAST_IDX=$((${#ARGS[@]} - 1))
    PROMPT_ARG="${ARGS[$LAST_IDX]}"
    FLAGS=("${ARGS[@]:0:$LAST_IDX}")
    if [ "${PROMPT_ARG#@}" != "$PROMPT_ARG" ]; then
        PROMPT_FILE="${PROMPT_ARG#@}"
        if [ ! -r "$PROMPT_FILE" ]; then
            echo "prompt file not readable: $PROMPT_FILE" >&2
            exit 2
        fi
        PROMPT="$(cat "$PROMPT_FILE")"
    else
        PROMPT="$PROMPT_ARG"
    fi
    cd /workspace
    exec claude -p "${FLAGS[@]}" "$PROMPT"
}

# Headful: full GUI stack (TigerVNC + Openbox + noVNC + kitty)
headful() {
    Xtigervnc "${DISPLAY}" -rfbport "${VNC_PORT}" -SecurityTypes None -AlwaysShared -geometry "${RESOLUTION}" -depth 24 &

    until xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; do
        sleep 0.1
    done

    openbox &

    (feh --bg-center /etc/bg.png && rm ~/.fehbg && wait) &

    websockify --web /usr/share/novnc/ "${NOVNC_PORT}" "localhost:${VNC_PORT}" &

    wait
}

setup

case "$1" in
    prompt)
        shift
        headless "$@"
        ;;
    *)
        headful
        ;;
esac

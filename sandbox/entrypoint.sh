#!/bin/bash
set -e

RESOLUTION="${RESOLUTION:-1920x1080}"
VNC_PORT="${VNC_PORT:-5900}"

# Start Xvfb
Xvfb "${DISPLAY}" -screen 0 "${RESOLUTION}x24" &
XVFB_PID=$!

# Wait for Xvfb
until xdpyinfo -display "${DISPLAY}" >/dev/null 2>&1; do
    sleep 0.1
done

# Start window manager
openbox &

# Start VNC server
x11vnc -display "${DISPLAY}" -rfbport "${VNC_PORT}" -forever -shared -nopw &

# Launch terminal
xterm &

exec sleep infinity

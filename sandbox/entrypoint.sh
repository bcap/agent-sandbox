#!/bin/bash
set -e

RESOLUTION="${RESOLUTION:-1920x1080}"
VNC_PORT="${VNC_PORT:-5900}"
NOVNC_PORT="${NOVNC_PORT:-6080}"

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

# Start noVNC (websockify)
websockify --web /usr/share/novnc/ "${NOVNC_PORT}" "localhost:${VNC_PORT}" &

# Load dark theme and launch terminal with claude; fall back to bash if claude exits
xrdb -merge /etc/xterm.Xresources
xterm -u8 -e bash -c "claude || exec bash" &

exec sleep infinity

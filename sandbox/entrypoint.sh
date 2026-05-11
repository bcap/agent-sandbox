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

# Start Xvfb
Xvfb "${DISPLAY}" -screen 0 "${RESOLUTION}x24" &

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

# Launch terminal with claude; fall back to bash if claude exits
LIBGL_ALWAYS_SOFTWARE=1 kitty --config /etc/kitty/kitty.conf bash -c "claude || exec bash" &

exec sleep infinity

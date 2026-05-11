FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    xvfb \
    openbox \
    x11vnc \
    xterm \
    x11-utils \
    novnc \
    websockify \
    && rm -rf /var/lib/apt/lists/*

RUN ln -s /usr/share/novnc/vnc.html /usr/share/novnc/index.html

# Ubuntu 24.04's chromium-browser apt package is a snap stub — won't work in Docker.
# Use Google Chrome stable from Google's repo instead (same engine, proper .deb).
RUN apt-get update && apt-get install -y --no-install-recommends curl gnupg \
    && curl -fsSL https://dl.google.com/linux/linux_signing_key.pub \
       | gpg --dearmor -o /usr/share/keyrings/google-chrome.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/google-chrome.gpg arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" \
       > /etc/apt/sources.list.d/google-chrome.list \
    && apt-get update && apt-get install -y --no-install-recommends google-chrome-stable \
    && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV DISPLAY=:1
ENV RESOLUTION=1920x1080
ENV VNC_PORT=5900
ENV NOVNC_PORT=6080

EXPOSE 5900
EXPOSE 6080

ENTRYPOINT ["/entrypoint.sh"]

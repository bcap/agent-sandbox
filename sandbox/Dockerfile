FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    xvfb \
    openbox \
    x11vnc \
    xterm \
    x11-utils \
    && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV DISPLAY=:1
ENV RESOLUTION=1920x1080
ENV VNC_PORT=5900

EXPOSE 5900

ENTRYPOINT ["/entrypoint.sh"]

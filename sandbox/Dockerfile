FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update
RUN apt-get upgrade -y
RUN apt-get install -y --no-install-recommends \
    xvfb \
    openbox \
    x11vnc \
    kitty \
    libgl1-mesa-dri \
    x11-utils \
    x11-xserver-utils \
    novnc \
    websockify \
    locales \
    curl \
    gnupg \
    ca-certificates

# Configure UTF-8
RUN locale-gen en_US.UTF-8

# novnc html in the default index page
RUN ln -s /usr/share/novnc/vnc.html /usr/share/novnc/index.html

# Ubuntu 24.04's chromium-browser apt package is a snap stub — won't work in Docker.
# Use Google Chrome stable from Google's repo instead (same engine, proper .deb).
RUN curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/google-chrome.gpg
RUN echo "deb [signed-by=/usr/share/keyrings/google-chrome.gpg arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list
RUN apt-get update
RUN apt-get install -y --no-install-recommends google-chrome-stable

# Install node
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
RUN apt-get install -y --no-install-recommends nodejs

# Install claude code
RUN npm install -g @anthropic-ai/claude-code

# Clean up apt cache
RUN rm -rf /var/lib/apt/lists/*

# Prepare and set endpoint to be executed
COPY kitty.conf /etc/kitty/kitty.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8
ENV DISPLAY=:1
ENV RESOLUTION=1920x1080
ENV VNC_PORT=5900
ENV NOVNC_PORT=6080

EXPOSE 5900
EXPOSE 6080

ENTRYPOINT ["/entrypoint.sh"]

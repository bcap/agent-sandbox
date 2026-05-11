# Builder stage: render desktop background PNG from motd text
FROM ubuntu:24.04 AS bg-builder
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update
RUN apt-get install -y --no-install-recommends imagemagick fonts-dejavu-core
RUN sed -i 's/rights="none" pattern="@\*"/rights="read|write" pattern="@*"/' /etc/ImageMagick-6/policy.xml
WORKDIR /out
COPY motd.txt motd.txt
RUN convert -size 2560x1440 xc:'#1e1e2e' -fill '#cdd6f4' -font DejaVu-Sans-Mono -pointsize 28 -gravity northwest -annotate +60+60 "@motd.txt" bg.png

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Install packages
RUN apt-get update
RUN apt-get upgrade -y
RUN apt-get install -y --no-install-recommends \
    tigervnc-standalone-server \
    openbox \
    kitty \
    libgl1-mesa-dri \
    x11-utils \
    x11-xserver-utils \
    feh \
    websockify \
    novnc \
    locales \
    curl \
    gnupg \
    ca-certificates \
    sudo \
    tini

# Ubuntu 24.04's chromium-browser apt package is a snap stub — won't work in Docker.
# Use Google Chrome stable from Google's repo instead (same engine, proper .deb).
RUN curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/google-chrome.gpg
RUN echo "deb [signed-by=/usr/share/keyrings/google-chrome.gpg arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list
RUN apt-get update
RUN apt-get install -y --no-install-recommends google-chrome-stable

# Install Node.js (current release) from NodeSource
RUN curl -fsSL https://deb.nodesource.com/setup_current.x | bash -
RUN apt-get install -y --no-install-recommends nodejs

# Install claude code
RUN npm install -g @anthropic-ai/claude-code

# Clean up apt cache
RUN rm -rf /var/lib/apt/lists/*

# Configure UTF-8
RUN locale-gen en_US.UTF-8

# Set the noVNC html in the default index page
RUN ln -s /usr/share/novnc/vnc.html /usr/share/novnc/index.html

# Create render group and non-root agent user with passwordless sudo
RUN groupadd -r render
RUN useradd -m -s /bin/bash -G video,render,sudo agent
RUN echo 'agent ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/agent

# Workspace and output dirs owned by agent
RUN mkdir -p /workspace /output
RUN chown agent:agent /workspace /output

# Claude Code default config (seeded into ~ at first boot if not already present)
COPY claude-defaults/ /etc/claude-defaults/

# Configure default terminal (user-level so `kitty` from shell picks it up)
RUN mkdir -p /home/agent/.config/kitty
COPY kitty.conf /home/agent/.config/kitty/kitty.conf
RUN chown -R agent:agent /home/agent/.config

# Openbox desktop right-click menu
COPY menu.xml /etc/xdg/openbox/menu.xml

# Chrome managed policy (disables sign-in, default-browser prompt, sync, etc.)
RUN mkdir -p /etc/opt/chrome/policies/managed
COPY chrome-policy.json /etc/opt/chrome/policies/managed/policy.json

# Desktop background (rendered in builder stage)
COPY --from=bg-builder /out/bg.png /etc/sandbox-bg.png

# Prepare entrypoint
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

USER agent

ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8
ENV DISPLAY=:1
ENV VNC_PORT=5900
ENV NOVNC_PORT=6080

EXPOSE 5900
EXPOSE 6080

ENTRYPOINT ["/usr/bin/tini", "--", "/entrypoint.sh"]

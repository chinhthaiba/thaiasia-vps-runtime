FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Europe/Berlin

# System tools, timezone, D-Bus, X11 utilities, and tini PID 1
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      gnupg \
      unzip \
      tzdata \
      procps \
      tini \
      openssl \
      dbus-x11 \
      x11-utils \
      xauth \
      xterm \
      iproute2 \
      sed \
    && ln -snf /usr/share/zoneinfo/Europe/Berlin /etc/localtime \
    && echo "Europe/Berlin" > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata

# Node.js 22 LTS (matching the Electron 45 VPS setup)
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && node -v && npm -v

# Runtime libraries required by Electron 45 on Ubuntu 24.04 (t64 package names)
RUN apt-get install -y --no-install-recommends \
      libnss3 \
      libnspr4 \
      libgbm1 \
      libasound2t64 \
      libgtk-3-0t64 \
      libxss1 \
      libxshmfence1 \
      libatk1.0-0t64 \
      libatk-bridge2.0-0t64 \
      libcups2t64 \
      libdrm2 \
      libxkbcommon0 \
      libxcomposite1 \
      libxdamage1 \
      libxfixes3 \
      libxrandr2 \
      libpango-1.0-0 \
      libcairo2 \
      libatspi2.0-0t64 \
      libxcursor1 \
      libxi6 \
      libxtst6 \
      fonts-noto \
      fonts-noto-color-emoji \
      fonts-dejavu \
      openbox \
      pcmanfm \
      adwaita-icon-theme \
      tigervnc-standalone-server \
      tigervnc-tools \
      novnc \
      websockify \
      python3-numpy \
    && rm -rf /var/lib/apt/lists/*

# Pelican / Pterodactyl runtime user
RUN useradd -m -d /home/container -s /bin/bash container

COPY entrypoint.sh /entrypoint.sh
COPY start-docker.sh /usr/local/bin/start-docker.sh
COPY novnc-login.html /usr/share/novnc/index.html
COPY novnc-autofill.js /usr/share/novnc/novnc-autofill.js

RUN sed -i 's/\r$//' /entrypoint.sh /usr/local/bin/start-docker.sh \
    && chmod 755 /entrypoint.sh /usr/local/bin/start-docker.sh \
    && chmod 644 /usr/share/novnc/index.html /usr/share/novnc/novnc-autofill.js \
    && (grep -q 'novnc-autofill\.js' /usr/share/novnc/vnc.html || sed -i 's|</body>|<script src="novnc-autofill.js"></script>\n</body>|' /usr/share/novnc/vnc.html)

USER container
ENV USER=container \
    HOME=/home/container \
    XDG_CONFIG_HOME=/home/container/.config \
    XDG_CACHE_HOME=/home/container/.cache \
    TZ=Europe/Berlin

WORKDIR /home/container

EXPOSE 6080

ENTRYPOINT ["/usr/bin/tini", "-s", "-g", "--", "/entrypoint.sh"]

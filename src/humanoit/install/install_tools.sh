#!/usr/bin/env bash
# System packages, Node.js, uv and Claude Code.
set -ex

curl -fsSL https://deb.nodesource.com/setup_24.x -o /tmp/nodesource_setup.sh
bash /tmp/nodesource_setup.sh
rm /tmp/nodesource_setup.sh

# The compilers are for the cloth solver and the optional text-to-motion setup
apt-get install -y --no-install-recommends \
        ca-certificates \
        cmake \
        curl \
        g++ \
        gimp \
        git \
        jq \
        make \
        nodejs \
        nomacs \
        ripgrep \
        unzip \
        wmctrl \
        x11-utils \
        xdg-utils \
        zenity

curl -fsSL https://astral.sh/uv/install.sh -o /tmp/uv.sh
UV_INSTALL_DIR=/usr/local/bin UV_NO_MODIFY_PATH=1 sh /tmp/uv.sh
rm /tmp/uv.sh

npm install -g --prefix /opt/npm-global @anthropic-ai/claude-code
/opt/npm-global/bin/claude --version

rm -rf "$HOME/.npm" /tmp/node-compile-cache
apt-get clean
rm -rf /var/lib/apt/lists/*

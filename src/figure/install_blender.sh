#!/usr/bin/env bash
# Installs Blender LTS, its add-ons and Blender's own connector for Claude. Then tests them.
# Same setup as the Figure Workshop workspace, but with a scene in meters.
set -ex

EXTENSIONS=https://extensions.blender.org/download
CONNECTOR=https://projects.blender.org/lab/blender_mcp/releases/download/v1.0.3
WORK=$(mktemp -d)
export HOME_DEFAULT=$HOME
export UV_TOOL_DIR=/opt/figure/tools UV_TOOL_BIN_DIR=/opt/figure/bin UV_PYTHON_INSTALL_DIR=/opt/figure/python

# The libraries Blender needs from the system
apt-get update
apt-get install -y --no-install-recommends \
        libegl1 \
        libgl1 \
        libgl1-mesa-dri \
        libice6 \
        libnotify-bin \
        libsm6 \
        libxfixes3 \
        libxi6 \
        libxkbcommon0 \
        libxrender1 \
        libxxf86vm1 \
        xz-utils
apt-get clean
rm -rf /var/lib/apt/lists/*

fetch() { # url sha256 file
    curl -fsSL --retry 3 "$1" -o "$3"
    echo "$2  $3" | sha256sum -c -
}

# The newest update of the 5.2 long-term release, which the add-ons are tested with
SERIES=5.2
VERSION=$(curl -fsSL "https://download.blender.org/release/Blender$SERIES/" \
    | grep -oP "blender-\K$SERIES\.[0-9]+(?=-linux-x64\.tar\.xz)" | sort -V | tail -1)
curl -fsSL "https://download.blender.org/release/Blender$SERIES/blender-$VERSION.sha256" -o "$WORK/sums"
fetch "https://download.blender.org/release/Blender$SERIES/blender-$VERSION-linux-x64.tar.xz" \
    "$(awk '/linux-x64/ {print $1}' "$WORK/sums")" "$WORK/blender.tar.xz"
mkdir -p /opt/figure/blender
tar -xJf "$WORK/blender.tar.xz" -C /opt/figure/blender --strip-components=1
rm "$WORK/blender.tar.xz"
ln -s /opt/figure/scripts/blender.sh /usr/local/bin/blender

# Add-ons, all GPL-3.0-or-later. In Blender's system folder, so they aren't copied into every session.
ADDONS=/opt/figure/blender/$SERIES/extensions/system
addon() { # id url sha256
    fetch "$2" "$3" "$WORK/$1.zip"
    mkdir -p "$ADDONS/$1"
    unzip -q "$WORK/$1.zip" -d "$ADDONS/$1"
}
SHA=00280f6862d0847597abbfc20efaa12147f676ff31bea774411d66e1716f6f6c
addon click_joints "$EXTENSIONS/sha256:$SHA/add-on-click-joints-v0.1.14.zip" $SHA
SHA=3e3121a8052d52ce1fe8fd13bc6431679018f0cf1cb51ac0224fc47073a8e12a
addon print3d_toolbox "$EXTENSIONS/sha256:$SHA/add-on-print3d-toolbox-v1.5.0.zip" $SHA
SHA=403f2eee3f34926ea78ad67c08d96318102b02a4d82494d4dab283f51f6f2fb9
addon ThreeMF_io "$EXTENSIONS/sha256:$SHA/add-on-threemf-io-v2.7.8.zip" $SHA
addon mcp "$CONNECTOR/mcp-1.0.3.zip" a7a9da816192502e5a0a202a396444e266b47d8fc4f74ad4698048bd43040707

# The connector's other half, which Claude Code starts
fetch "$CONNECTOR/blender-1.0.3.mcpb" d6fe04dd17767f7c7fb452142f1f0e6787db575db49f3976a166142683b5b97e "$WORK/mcpb.zip"
unzip -q "$WORK/mcpb.zip" -d "$WORK/mcpb"
export HOME=$WORK/home
mkdir -p "$HOME"
uv tool install --no-cache "$WORK/mcpb"

# Preferences and the start scene go in the default profile
cp /tmp/figure-build/figure_tools.py "/opt/figure/blender/$SERIES/scripts/modules/"
export HOME=$HOME_DEFAULT
# Blender looks for sound even with -noaudio. As root that takes over PulseAudio's folder, and then sessions
# can't start, so give it another one here.
SOUND=$PULSE_RUNTIME_PATH
export PULSE_RUNTIME_PATH=$WORK/pulse
BLENDER="/opt/figure/scripts/blender.sh -noaudio"
$BLENDER -b --factory-startup --online-mode --python-exit-code 1 -P /tmp/figure-build/setup_blender.py
# Persistent profiles made before Blender was added get their copy from here
cp -r "$HOME/.config/blender" /opt/figure/profile
chmod -R a+rX /opt/figure/profile

# Test an animated character, then the way from a file to jointed parts, and the connector
mkdir -p "$WORK/out"
$BLENDER -b --python-exit-code 1 -P /tmp/figure-build/test_character.py -- "$WORK/out" > "$WORK/log" 2>&1 \
    || { cat "$WORK/log"; exit 1; }
grep "CHARACTER TEST PASSED" "$WORK/log"
$BLENDER -b --python-exit-code 1 -P /tmp/figure-build/test_blender.py -- "$WORK/out" > "$WORK/log" 2>&1 \
    || { cat "$WORK/log"; exit 1; }
grep "FIGURE TEST PASSED" "$WORK/log"
$BLENDER -b -c blender_mcp > "$WORK/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 30); do (: < /dev/tcp/localhost/9876) 2> /dev/null && break; sleep 1; done
"$UV_TOOL_DIR/blender-mcp/bin/python" /tmp/figure-build/test_connector.py "$UV_TOOL_BIN_DIR/blender-mcp"
kill $SERVER

find /opt/figure/blender -name __pycache__ -path "*extensions*" -prune -exec rm -rf {} +
rm -rf "$WORK" "$HOME/.cache" /tmp/figure-build /tmp/claude* /tmp/click_joints \
    /tmp/blender_* /tmp/node-compile-cache /tmp/uv-*
[ "$(stat -c %u "$SOUND")" = 1000 ]

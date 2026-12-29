#!/usr/bin/env bash
# Opens the Humanoit editor next to a terminal running Claude Code.
set -x
. /opt/humanoit/scripts/project.sh

/usr/bin/filter_ready
/usr/bin/desktop_ready

# Kasm's default profile is world-writable; keep other accounts out of the home folder.
chmod go-w "$HOME"

# Tell Claude Code about Humanoit's MCP server and Blender's connector. An existing choice (persistent profiles) is kept.
CONFIG=$HOME/.claude.json
[ -s "$CONFIG" ] || (umask 077; echo '{}' > "$CONFIG")
if MERGED=$(jq --arg server "$APP/mcp/server.mjs" --arg editor "$EDITOR_ORIGIN" '.mcpServers =
        ({"humanoit": {"type": "stdio", "command": "/usr/bin/node", "args": [$server, $editor], "env": {}},
          "blender": {"type": "stdio", "command": "/opt/figure/bin/blender-mcp", "args": [],
            "env": {"BLENDER_PATH": "/opt/figure/scripts/blender.sh"}}}
        + (.mcpServers // {}))' "$CONFIG"); then
    printf '%s\n' "$MERGED" > "$CONFIG"
fi

# The editor on the left, Claude Code on the right
tile() {
    local area x y w h left
    area=$(wmctrl -d | awk '$2 == "*" {print $8, $9}')
    IFS=', x' read -r x y w h <<< "$area"
    [ -n "$h" ] || return
    left=$((w * 13 / 20))
    place "$1" "$x" "$y" "$left" "$h"
    place "$2" $((x + left)) "$y" $((w - left)) "$h"
}
place() {
    local win=$1 frame l r t b
    [ -n "$win" ] || return
    wmctrl -i -r "$win" -b remove,maximized_vert,maximized_horz
    # Window sizes leave out the title bar and borders
    frame=$(xprop -id "$win" _NET_FRAME_EXTENTS | sed -n 's/.*= //p')
    IFS=', ' read -r l r t b <<< "${frame:-0, 0, 0, 0}"
    wmctrl -i -r "$win" -e "0,$2,$3,$(($4 - l - r)),$(($5 - t - b))"
}
find_window() { wmctrl -lx | awk -v class="$1" 'tolower($3) ~ class {print $1; exit}'; }

if [ -z "$DISABLE_CUSTOM_STARTUP" ]; then
    ensure_project
    /opt/humanoit/scripts/humanoit.sh &
    /opt/humanoit/scripts/claude_terminal.sh &

    # The browser resizes the desktop when the user connects, so keep the layout in step for the
    # first five minutes, then leave the windows alone.
    set +x
    LAST=""
    for _ in $(seq 300); do
        EDITOR=$(find_window google-chrome)
        TERMINAL=$(find_window xfce4-terminal)
        NOW="$EDITOR $TERMINAL $(xdpyinfo | awk '/dimensions:/ {print $2}')"
        if [ "$NOW" != "$LAST" ]; then
            sleep 1
            tile "$EDITOR" "$TERMINAL"
            LAST=$NOW
        fi
        sleep 1
    done
fi

# Kasm starts this script again whenever it exits
exec sleep infinity

# Sourced by the launchers: Claude's instructions and skills in ~/Humanoit, and Blender's settings.
. /opt/humanoit/scripts/env.sh

ensure_project() {
    mkdir -p "$HUMANOIT_PROJECTS" "$HUMANOIT_HOME/References" "$HUMANOIT_HOME/.claude/skills"
    # Replace the instructions from before Blender was added, unless the user changed them
    echo "4998a525b6daacdc65291236dcca851bbed63a30b39fce28207c46e3ca319f47  $HUMANOIT_HOME/CLAUDE.md" |
        sha256sum -c --status 2>/dev/null && rm "$HUMANOIT_HOME/CLAUDE.md"
    cp -r --update=none /opt/humanoit/project/. "$HUMANOIT_HOME/"
    # The same for profiles without Blender's settings and icon
    if [ ! -e "$HOME/.config/blender/5.2/config/userpref.blend" ]; then
        mkdir -p "$HOME/.config/blender" "$HOME/Desktop"
        cp -r --update=none /opt/figure/profile/. "$HOME/.config/blender/"
        cp /usr/share/applications/figure-blender.desktop "$HOME/Desktop/"
        chmod +x "$HOME/Desktop/figure-blender.desktop"
    fi
    local skill
    for skill in "$APP"/skills/*/ /opt/humanoit/skills/*/; do
        ln -sfn "${skill%/}" "$HUMANOIT_HOME/.claude/skills/$(basename "$skill")"
    done
    ln -sfn "$APP/mcp" "$HUMANOIT_HOME/.claude/skills/humanoit"
}

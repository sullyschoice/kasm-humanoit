# Sourced by the launchers: Claude's instructions and Humanoit's own skills, in ~/Humanoit.
. /opt/humanoit/scripts/env.sh

ensure_project() {
    mkdir -p "$HUMANOIT_PROJECTS" "$HUMANOIT_HOME/References" "$HUMANOIT_HOME/.claude/skills"
    cp -r --update=none /opt/humanoit/project/. "$HUMANOIT_HOME/"
    local skill
    for skill in "$APP"/skills/*/; do
        ln -sfn "${skill%/}" "$HUMANOIT_HOME/.claude/skills/$(basename "$skill")"
    done
    ln -sfn "$APP/mcp" "$HUMANOIT_HOME/.claude/skills/humanoit"
}

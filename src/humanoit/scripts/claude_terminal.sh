#!/usr/bin/env bash
# Claude Code in a terminal, in the Humanoit folder. Leaves a shell open when Claude exits.
. /opt/humanoit/scripts/project.sh
ensure_project
exec xfce4-terminal --title="Claude Code" --working-directory="$HUMANOIT_HOME" \
    -x bash -c 'claude; exec bash'

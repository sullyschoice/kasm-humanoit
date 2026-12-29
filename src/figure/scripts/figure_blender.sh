#!/usr/bin/env bash
# Blender for the desktop: gets 299 Tools on first use. Opens a .blend file if one is given.
. /opt/humanoit/scripts/project.sh
ensure_project
cd "$HUMANOIT_PROJECTS" || exit 1

ARGS=()
if /opt/figure/scripts/get_299_tools.sh; then
    ARGS+=(-P /opt/figure/scripts/first_run.py)
fi
exec /opt/figure/scripts/blender.sh "$@" "${ARGS[@]}"

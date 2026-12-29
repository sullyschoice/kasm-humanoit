#!/usr/bin/env bash
# The Humanoit editor, its Companion and MCP server, and the text-to-motion bridge.
set -ex
. "$(dirname "$0")/versions.sh"
APP=/opt/humanoit/app

get_source azakhary/humanoit "$HUMANOIT_REV" $APP
get_source koblavi/humanoit-ardy "$MOTION_REV" /opt/humanoit/motion
rm -rf /opt/humanoit/motion/.git $APP/.git

cd $APP
npm ci --no-audit --no-fund
# The build needs more than Node's default 2 GB on smaller machines
NODE_OPTIONS=--max-old-space-size=5120 HUMANOIT_HOME=/tmp/humanoit-home npm run build:web

# Humanoit's MIT license covers its code but not its pictures and data, so those stay out of this
# public image. first_run.mjs downloads them from the author's repository when the user starts it.
HUMANOIT_REV=$HUMANOIT_REV node "$(dirname "$0")/remove_artwork.mjs"
rm -rf docs/images

# first_run.mjs puts the pictures back here
chown -R 1000:0 output/web
rm -rf /tmp/humanoit-home "$HOME/.npm"

#!/usr/bin/env bash
# 299 Tools is free to use but doesn't say others may pass it on, so it isn't in the image: each user gets
# it from its author. Exits 0 when it still has to be turned on, which first_run.py does and then marks as done.
[ "${GET_299_TOOLS:-1}" = 1 ] || exit 1
ADDONS=$HOME/.config/blender/5.2/scripts/addons
MARK=$HOME/.config/blender/5.2/299-tools-installed
[ -e "$MARK" ] && exit 1
[ -d "$ADDONS/addon_299_tools_7set" ] && exit 0

URL="https://299modelworks.com/download.php?file=addon"
SHA=9997962e376bb54d971e7b9ceb69d3c5885aaf5e5dac6c78543b3211d6a63849
ZIP=$(mktemp)
trap 'rm -f "$ZIP"' EXIT
if curl -fsSL --connect-timeout 10 --max-time 40 "$URL" -o "$ZIP"; then
    if echo "$SHA  $ZIP" | sha256sum -c --status -; then
        mkdir -p "$ADDONS" && unzip -qo "$ZIP" -d "$ADDONS" && exit 0
    fi
    WHY="Its author has changed the download since this workspace was tested."
else
    WHY="The download didn't work. It's tried again the next time Blender starts."
fi
notify-send "299 Tools isn't installed" "$WHY You can get it at 299modelworks.com and add it in Blender's preferences." || true
exit 1

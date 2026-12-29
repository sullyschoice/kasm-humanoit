#!/usr/bin/env bash
# Opens the Humanoit editor. The first time, it asks about the terms and downloads the character.
. /opt/humanoit/scripts/env.sh
TITLE=Humanoit
# Written by Kasm when the workspace has the launch form from the registry
LAUNCH_FORM=/dockerstartup/launch_selections.json
FIRST_RUN="node /opt/humanoit/scripts/first_run.mjs"

accepted() {
    [ "$HUMANOIT_ACCEPT_TERMS" = 1 ] ||
        jq -e '.epic_terms == "accept" and .humanoit_terms == "accept"' "$LAUNCH_FORM" >/dev/null 2>&1
}

exec 8>/tmp/humanoit-launcher.lock
flock -n 8 || exit 0

if ! $FIRST_RUN --check; then
    if ! accepted; then
        zenity --question --title "$TITLE" --width 520 --icon=dialog-information \
            --ok-label "I accept, download" --cancel-label "Not now" --text "\
Humanoit needs its character and content files, about 150 MB. They have their own terms, so they are downloaded from the publisher instead of coming with this workspace.

• The character is MetaHuman data from Epic Games: <a href=\"https://www.unrealengine.com/eula/unrealengine\">Unreal Engine license</a>
• Presets, hair and pictures: <a href=\"https://github.com/azakhary/humanoit/blob/dev/LICENSES.md\">Humanoit content terms</a>

Do you accept these terms?" 8>&- || exit 0
    fi
    mkdir -p "$HUMANOIT_HOME/Logs"
    $FIRST_RUN --install 2>"$HUMANOIT_HOME/Logs/first-run.log" \
        | zenity --progress --auto-close --no-cancel --title "$TITLE" --width 420 --text "Starting the download…" 8>&-
    if ! $FIRST_RUN --check; then
        zenity --error --title "$TITLE" --width 420 8>&- \
            --text "The files could not be downloaded. Check the internet connection, then open Humanoit from the desktop to try again."
        exit 1
    fi
fi

/opt/humanoit/scripts/services.sh 8>&-
for _ in $(seq 60); do
    curl -fso /dev/null $EDITOR_ORIGIN/ && break
    sleep 1
done
exec google-chrome --new-window "$EDITOR_ORIGIN/" 8>&-

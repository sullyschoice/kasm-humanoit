#!/usr/bin/env bash
# Starts Humanoit's local services and keeps them running. Safe to call again.
. /opt/humanoit/scripts/env.sh
LOGS=$HUMANOIT_HOME/Logs
mkdir -p "$LOGS" "$HUMANOIT_PROJECTS" "$HUMANOIT_HOME/Caches"
cp -r --update=none /opt/humanoit/cloth-home/Caches/. "$HUMANOIT_HOME/Caches/"

keep_running() {
    local name=$1; shift
    (
        flock -n 9 || exit 0
        while :; do "$@" 9>&-; sleep 3; done
    ) 9>"/tmp/humanoit-$name.lock" >>"$LOGS/$name.log" 2>&1 &
}

keep_running editor node $APP/scripts/start-editor.mjs --preview --port 5848
keep_running companion node $APP/companion/main.mjs
keep_running motion /opt/humanoit/scripts/motion_service.sh

# The first cloth test compiles the solver for this processor. Do it now so the editor doesn't wait.
(
    flock -n 9 || exit 0
    [ -e "$HUMANOIT_HOME/Caches/warp" ] && exit 0
    nice node -e "import('$APP/companion/native.mjs').then(async native =>
        console.log(await native.nativeCapabilities('cloth'), await native.nativeCapabilities('garment')))"
) 9>/tmp/humanoit-warmup.lock >>"$LOGS/cloth.log" 2>&1 &

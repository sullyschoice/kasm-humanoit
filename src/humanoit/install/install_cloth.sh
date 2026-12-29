#!/usr/bin/env bash
# Humanoit's cloth solvers, set up with its own script. The script ends with a test of each solver.
set -ex
. "$(dirname "$0")/versions.sh"

get_source azakhary/humanoit "$HUMANOIT_REV" /tmp/humanoit
export FORMA_NEDO_HOME=/opt/humanoit/cloth HUMANOIT_HOME=/opt/humanoit/cloth-home
sh /tmp/humanoit/scripts/cloth-bake/setup.sh | tee /tmp/cloth.log
[ "$(grep -c '"backend"' /tmp/cloth.log)" = 2 ]

# Keep the small contact library. The other caches are made for the build machine's processor.
rm -rf /tmp/humanoit /tmp/cloth.log "$HUMANOIT_HOME/Caches/uv" "$HUMANOIT_HOME/Caches/warp"
rm -rf /opt/humanoit/cloth/metal/.git
# The setup script makes its cache private to root
chmod -R a+rX /opt/humanoit/cloth-home

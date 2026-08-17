#!/bin/bash
# Rebuild and restart the 3.0 test build on Ubuntu.
# Toolchain lives in ~/lukice-linux-deps, so ~/lukice_env.sh must be sourced;
# a plain non-login SSH shell cannot find cmake/clang.
#
#   ./rebuild_lukice_3.sh
set -e

source "$HOME/lukice_env.sh"
cd "$HOME/lukice_pos_3"

APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbw5h55UMep7iccOVU3171uAnvG4sLsZsVV6m4v81X4JwCmljFAYGOJSuQP5aNRB0UJCYA/exec}"

pkill -x lukice_pos_3 || true
sleep 1

flutter build linux --debug --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL"
echo BUILD_DONE

nohup setsid sg lp -c "$HOME/run_lukice_pos_3.sh" >/tmp/lukice3.log 2>&1 < /dev/null &
sleep 3
pgrep -x lukice_pos_3 >/dev/null && echo RESTART_OK || echo RESTART_FAILED

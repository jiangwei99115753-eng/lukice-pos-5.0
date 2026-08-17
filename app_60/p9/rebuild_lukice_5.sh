#!/bin/bash
# Rebuild and restart the 5.0 merchant Linux build on Ubuntu.
# Points at the 5.0 Apps Script Web App + new spreadsheet (not 4.0).
set -e

source "$HOME/lukice_env.sh"
cd "$HOME/lukice_pos_5"

APPS_SCRIPT_URL="${APPS_SCRIPT_URL:-https://script.google.com/macros/s/AKfycbz9ci8uxhIqsiHGTw4wUPlwhOANDeQufcVn-owieUBYCE-7LQuLRNQIbh1jq6HIRkwtuA/exec}"

pkill -f '/lukice_pos_5$' 2>/dev/null || true
pkill -f 'bundle/lukice_pos_5' 2>/dev/null || true
sleep 1

flutter build linux --release \
  --dart-define=APPS_SCRIPT_URL="$APPS_SCRIPT_URL" \
  --dart-define=LINUX_BINARY_NAME=lukice_pos_5
echo BUILD_DONE

cat > "$HOME/run_lukice_pos_5.sh" <<'EOS'
#!/bin/bash
source "$HOME/lukice_env.sh"
cd "$HOME/lukice_pos_5/build/linux/x64/release/bundle"
exec ./lukice_pos_5
EOS
chmod +x "$HOME/run_lukice_pos_5.sh"

nohup setsid sg lp -c "$HOME/run_lukice_pos_5.sh" >/tmp/lukice5.log 2>&1 < /dev/null &
sleep 3
pgrep -af lukice_pos_5 | head -5 || true
echo RESTART_OK

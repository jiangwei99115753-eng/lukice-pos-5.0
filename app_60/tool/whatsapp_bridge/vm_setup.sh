#!/usr/bin/env bash
# Install + run WhatsApp bridge on the VM (called by deploy_compute_engine.sh).
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/lukice-wa-bridge}"
TOKEN="${BRIDGE_TOKEN:?BRIDGE_TOKEN required}"
PORT="${PORT:-8080}"
REPORT_SPREADSHEET_ID="${REPORT_SPREADSHEET_ID:-}"
REPORT_TIME_ZONE="${REPORT_TIME_ZONE:-Asia/Vientiane}"
# 2.0/4.0 Sheet + 5.0 Server own the schedule; bridge is /send only.
REPORT_SCHEDULER_ENABLED="${REPORT_SCHEDULER_ENABLED:-false}"

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends ca-certificates curl git build-essential

# Node 20
if ! command -v node >/dev/null 2>&1 || [[ "$(node -v 2>/dev/null | tr -d v | cut -d. -f1)" -lt 20 ]]; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt-get install -y nodejs
fi

mkdir -p "$APP_DIR/auth_info"
cd "$APP_DIR"
npm install --omit=dev

cat > /etc/systemd/system/lukice-wa-bridge.service <<EOF
[Unit]
Description=Lukice WhatsApp bridge
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
Environment=PORT=${PORT}
Environment=BRIDGE_TOKEN=${TOKEN}
Environment=AUTH_DIR=${APP_DIR}/auth_info
Environment=NODE_ENV=production
Environment=REPORT_SPREADSHEET_ID=${REPORT_SPREADSHEET_ID}
Environment=REPORT_TIME_ZONE=${REPORT_TIME_ZONE}
Environment=REPORT_SCHEDULER_ENABLED=false
ExecStart=/usr/bin/node ${APP_DIR}/server.js
Restart=always
RestartSec=5
User=root

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable lukice-wa-bridge
systemctl restart lukice-wa-bridge
systemctl --no-pager --full status lukice-wa-bridge | head -20
echo "VM setup OK — listening on :${PORT}"

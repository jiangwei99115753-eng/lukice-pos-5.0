#!/usr/bin/env bash
# One-shot deploy of the 5.0 server to a GCP VM via docker compose.
# Prereqs on the VM: docker + docker compose plugin. This script installs them
# if missing (Debian/Ubuntu), copies the repo, and brings the stack up.
#
# Usage:
#   VM=lukice-pos-server ZONE=asia-southeast1-b ./scripts/deploy_vm.sh
#
# Dedicated 5.0 VM only. Do NOT deploy onto lukice-wa-bridge.
# 5.0 Sheet is isolated (not the 2.0/4.0 live spreadsheet).
set -euo pipefail

VM="${VM:?set VM=<instance-name>}"
ZONE="${ZONE:?set ZONE=<gcp-zone>}"
REMOTE_DIR="${REMOTE_DIR:-/opt/lukice/server}"
LOCAL_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "== Ensuring docker on ${VM} (${ZONE}) =="
gcloud compute ssh "${VM}" --zone "${ZONE}" --command '
  set -e
  if ! command -v docker >/dev/null 2>&1; then
    curl -fsSL https://get.docker.com | sudo sh
  fi
  sudo mkdir -p '"${REMOTE_DIR}"' && sudo chown -R "$USER" '"${REMOTE_DIR}"'
'

echo "== Copying server sources =="
gcloud compute scp --recurse --zone "${ZONE}" \
  "${LOCAL_DIR}/src" "${LOCAL_DIR}/db" "${LOCAL_DIR}/package.json" \
  "${LOCAL_DIR}/package-lock.json" "${LOCAL_DIR}/tsconfig.json" \
  "${LOCAL_DIR}/Dockerfile" "${LOCAL_DIR}/docker-compose.yml" \
  "${LOCAL_DIR}/.dockerignore" \
  "${VM}:${REMOTE_DIR}/"

echo "== NOTE: copy .env and secrets/sheets-sa.json manually (never commit them):"
echo "   gcloud compute scp --zone ${ZONE} .env ${VM}:${REMOTE_DIR}/.env"
echo "   gcloud compute scp --zone ${ZONE} secrets/sheets-sa.json ${VM}:${REMOTE_DIR}/secrets/sheets-sa.json"

echo "== Bringing up stack =="
gcloud compute ssh "${VM}" --zone "${ZONE}" --command '
  set -e
  cd '"${REMOTE_DIR}"'
  mkdir -p secrets
  # Admin app on laptops must reach the API; keep Postgres on localhost only.
  sed -i "s/127.0.0.1:8090:8090/8090:8090/" docker-compose.yml || true
  sudo docker compose up -d --build
  sudo docker compose ps
'

echo "Done. Health: curl http://127.0.0.1:8090/readyz (on the VM)"

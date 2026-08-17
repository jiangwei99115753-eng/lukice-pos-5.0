#!/usr/bin/env bash
# Create/update a Compute Engine VM running lukice-wa-bridge.
#
# Usage:
#   export BRIDGE_TOKEN='long-random-secret'   # optional; generated if empty
#   ./tool/whatsapp_bridge/deploy_compute_engine.sh
#
# Then set Apps Script:
#   WHATSAPP_GATEWAY_URL=http://EXTERNAL_IP:8080
#   WHATSAPP_BRIDGE_TOKEN=...
#   WHATSAPP_ENABLED=true
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PROJECT="${GOOGLE_CLOUD_PROJECT:-$(gcloud config get-value project 2>/dev/null)}"
ZONE="${ZONE:-asia-southeast1-b}"
INSTANCE="${INSTANCE:-lukice-wa-bridge}"
MACHINE="${MACHINE:-e2-micro}"
PORT="${PORT:-8080}"
TOKEN="${BRIDGE_TOKEN:-}"
REPORT_SPREADSHEET_ID="${REPORT_SPREADSHEET_ID:-1KPp7DVq0rwwo1w4simQCDTsIhMNhmreBfmaOe1L_Xyg}"
REPORT_TIME_ZONE="${REPORT_TIME_ZONE:-Asia/Vientiane}"
REPORT_SERVICE_ACCOUNT="${REPORT_SERVICE_ACCOUNT:-lukice-wa-reporter}"
REPORT_SERVICE_ACCOUNT_EMAIL="${REPORT_SERVICE_ACCOUNT}@${PROJECT}.iam.gserviceaccount.com"

if [[ -z "${PROJECT}" || "${PROJECT}" == "(unset)" ]]; then
  echo "Set project: gcloud config set project YOUR_PROJECT"
  exit 1
fi
if [[ -z "${TOKEN}" ]]; then
  if [[ -f /tmp/wa_bridge_token.txt ]]; then
    TOKEN="$(cat /tmp/wa_bridge_token.txt)"
    echo "Reusing token from /tmp/wa_bridge_token.txt"
  else
    TOKEN="$(openssl rand -hex 24)"
    echo "$TOKEN" > /tmp/wa_bridge_token.txt
    echo "Generated BRIDGE_TOKEN=${TOKEN}"
  fi
fi

echo "Project=${PROJECT} Zone=${ZONE} Instance=${INSTANCE} Machine=${MACHINE}"

gcloud services enable compute.googleapis.com sheets.googleapis.com --project="${PROJECT}"

if ! gcloud iam service-accounts describe "${REPORT_SERVICE_ACCOUNT_EMAIL}" --project="${PROJECT}" &>/dev/null; then
  gcloud iam service-accounts create "${REPORT_SERVICE_ACCOUNT}" \
    --project="${PROJECT}" \
    --display-name="Lukice WhatsApp read-only reporter"
fi

# Firewall: allow Apps Script / browsers to hit the bridge (auth via token).
if ! gcloud compute firewall-rules describe lukice-wa-bridge-8080 --project="${PROJECT}" &>/dev/null; then
  gcloud compute firewall-rules create lukice-wa-bridge-8080 \
    --project="${PROJECT}" \
    --allow="tcp:${PORT}" \
    --target-tags=lukice-wa-bridge \
    --description="Lukice WhatsApp bridge HTTP" \
    --quiet
fi

EXISTS="$(gcloud compute instances describe "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --format='value(name)' 2>/dev/null || true)"
if [[ -z "${EXISTS}" ]]; then
  echo "Creating VM ${INSTANCE}…"
  gcloud compute instances create "${INSTANCE}" \
    --project="${PROJECT}" \
    --zone="${ZONE}" \
    --machine-type="${MACHINE}" \
    --image-family=debian-12 \
    --image-project=debian-cloud \
    --boot-disk-size=20GB \
    --boot-disk-type=pd-standard \
    --tags=lukice-wa-bridge \
    --service-account="${REPORT_SERVICE_ACCOUNT_EMAIL}" \
    --scopes="https://www.googleapis.com/auth/spreadsheets.readonly" \
    --quiet
else
  echo "VM already exists — will update app files and restart service."
  gcloud compute instances add-tags "${INSTANCE}" \
    --project="${PROJECT}" \
    --zone="${ZONE}" \
    --tags=lukice-wa-bridge \
    --quiet || true
  CURRENT_SERVICE_ACCOUNT="$(gcloud compute instances describe "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --format='value(serviceAccounts[0].email)')"
  if [[ "${CURRENT_SERVICE_ACCOUNT}" != "${REPORT_SERVICE_ACCOUNT_EMAIL}" ]]; then
    echo "Binding read-only report service account (one-time VM restart)…"
    gcloud compute instances stop "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --quiet
    gcloud compute instances set-service-account "${INSTANCE}" \
      --zone="${ZONE}" \
      --project="${PROJECT}" \
      --service-account="${REPORT_SERVICE_ACCOUNT_EMAIL}" \
      --scopes="https://www.googleapis.com/auth/spreadsheets.readonly" \
      --quiet
    gcloud compute instances start "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --quiet
  fi
fi

echo "Waiting for SSH…"
for i in $(seq 1 30); do
  if gcloud compute ssh "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --command="echo ok" --quiet 2>/dev/null; then
    break
  fi
  sleep 5
done

echo "Uploading app…"
gcloud compute ssh "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --command="sudo mkdir -p /opt/lukice-wa-bridge && sudo chown \$(whoami) /opt/lukice-wa-bridge" --quiet
gcloud compute scp \
  "${ROOT}/server.js" \
  "${ROOT}/report_service.js" \
  "${ROOT}/package.json" \
  "${ROOT}/vm_setup.sh" \
  "${INSTANCE}:/opt/lukice-wa-bridge/" \
  --zone="${ZONE}" \
  --project="${PROJECT}" \
  --quiet

# package-lock if present
if [[ -f "${ROOT}/package-lock.json" ]]; then
  gcloud compute scp "${ROOT}/package-lock.json" "${INSTANCE}:/opt/lukice-wa-bridge/" --zone="${ZONE}" --project="${PROJECT}" --quiet || true
fi

echo "Installing on VM…"
gcloud compute ssh "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --command="
  sudo BRIDGE_TOKEN='${TOKEN}' PORT='${PORT}' APP_DIR=/opt/lukice-wa-bridge \
    REPORT_SPREADSHEET_ID='${REPORT_SPREADSHEET_ID}' REPORT_TIME_ZONE='${REPORT_TIME_ZONE}' \
    bash /opt/lukice-wa-bridge/vm_setup.sh
" --quiet

IP="$(gcloud compute instances describe "${INSTANCE}" --zone="${ZONE}" --project="${PROJECT}" --format='get(networkInterfaces[0].accessConfigs[0].natIP)')"
URL="http://${IP}:${PORT}"

echo ""
echo "=== Compute Engine WhatsApp bridge ==="
echo "Instance: ${INSTANCE} (${ZONE})"
echo "URL:      ${URL}"
echo "Token:    ${TOKEN}"
echo "Reader:   ${REPORT_SERVICE_ACCOUNT_EMAIL}"
echo ""
echo "1) Share the 3.0 Google Sheet with this Viewer email:"
echo "   ${REPORT_SERVICE_ACCOUNT_EMAIL}"
echo "2) Scan QR (browser):"
echo "   ${URL}/qr?token=${TOKEN}"
echo "3) Finance Apps Script → Script properties:"
echo "   WHATSAPP_ENABLED=true"
echo "   WHATSAPP_GATEWAY_URL=${URL}"
echo "   WHATSAPP_BRIDGE_TOKEN=${TOKEN}"
echo "4) 2.0/4.0: install Sheet midnight triggers (installWhatsAppMidnightTriggers)."
echo "   5.0: Server owns report schedule. Bridge is POST /send only — no /reports."
echo ""
echo "Optional — stop Cloud Run to save money:"
echo "  gcloud run services update lukice-wa-bridge --region=asia-southeast1 --min-instances=0 --project=${PROJECT}"
echo "  # or delete: gcloud run services delete lukice-wa-bridge --region=asia-southeast1 --project=${PROJECT}"
echo ""
echo "Test:"
echo "  curl -s -X POST '${URL}/send' -H 'Content-Type: application/json' -H 'X-Bridge-Token: ${TOKEN}' -d '{\"to\":\"85620…\",\"text\":\"hello from CE\"}'"

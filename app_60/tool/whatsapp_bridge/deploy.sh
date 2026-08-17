#!/usr/bin/env bash
# Deploy Lukice WhatsApp bridge to Cloud Run.
# Usage:
#   export BRIDGE_TOKEN='long-random-secret'
#   ./tool/whatsapp_bridge/deploy.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

PROJECT="${GOOGLE_CLOUD_PROJECT:-$(gcloud config get-value project 2>/dev/null)}"
REGION="${REGION:-asia-southeast1}"
SERVICE="${SERVICE:-lukice-wa-bridge}"
TOKEN="${BRIDGE_TOKEN:-}"

if [[ -z "${PROJECT}" || "${PROJECT}" == "(unset)" ]]; then
  echo "Set gcloud project first: gcloud config set project YOUR_PROJECT"
  exit 1
fi
if [[ -z "${TOKEN}" ]]; then
  TOKEN="$(openssl rand -hex 24)"
  echo "Generated BRIDGE_TOKEN=${TOKEN}"
  echo "Save this — Apps Script property WHATSAPP_BRIDGE_TOKEN"
fi

echo "Project=${PROJECT} Region=${REGION} Service=${SERVICE}"

gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com \
  --project="${PROJECT}"

gcloud run deploy "${SERVICE}" \
  --project="${PROJECT}" \
  --region="${REGION}" \
  --source="${ROOT}" \
  --allow-unauthenticated \
  --min-instances=1 \
  --max-instances=1 \
  --no-cpu-throttling \
  --memory=512Mi \
  --cpu=1 \
  --timeout=300 \
  --set-env-vars="BRIDGE_TOKEN=${TOKEN},AUTH_DIR=/app/auth_info" \
  --quiet

URL="$(gcloud run services describe "${SERVICE}" --project="${PROJECT}" --region="${REGION}" --format='value(status.url)')"

echo ""
echo "=== Cloud Run WhatsApp bridge ==="
echo "URL:   ${URL}"
echo "Token: ${TOKEN}"
echo ""
echo "1) Link phone (open in browser):"
echo "   ${URL}/qr?token=${TOKEN}"
echo "2) Apps Script → Project properties (Script properties):"
echo "   WHATSAPP_ENABLED=true"
echo "   WHATSAPP_GATEWAY_URL=${URL}"
echo "   WHATSAPP_BRIDGE_TOKEN=${TOKEN}"
echo "   WHATSAPP_TO=85620xxxxxxxx   # digits, country code, no +"
echo "3) Re-paste FinanceReport.gs, menu Install midnight triggers"
echo ""
echo "Test:"
echo "  curl -s -X POST '${URL}/send' -H 'Content-Type: application/json' -H 'X-Bridge-Token: ${TOKEN}' -d '{\"to\":\"85620…\",\"text\":\"hello from Cloud Run\"}'"

#!/usr/bin/env bash
# Create a Google service account for read-only Sheets access and emit a key.
# Then share the target spreadsheet with the printed service-account email.
#
# Usage: PROJECT=deft-idiom-361411 ./scripts/create_service_account.sh
set -euo pipefail

PROJECT="${PROJECT:-$(gcloud config get-value project 2>/dev/null)}"
SA_NAME="${SA_NAME:-lukice-pos-sheets}"
SA_EMAIL="${SA_NAME}@${PROJECT}.iam.gserviceaccount.com"
KEY_OUT="${KEY_OUT:-./secrets/sheets-sa.json}"

echo "Project:        ${PROJECT}"
echo "Service account:${SA_EMAIL}"

gcloud services enable sheets.googleapis.com --project "${PROJECT}" || true

if ! gcloud iam service-accounts describe "${SA_EMAIL}" --project "${PROJECT}" >/dev/null 2>&1; then
  gcloud iam service-accounts create "${SA_NAME}" \
    --project "${PROJECT}" \
    --display-name "Lukice POS 5.0 Sheets reader"
fi

mkdir -p "$(dirname "${KEY_OUT}")"
gcloud iam service-accounts keys create "${KEY_OUT}" \
  --iam-account "${SA_EMAIL}" \
  --project "${PROJECT}"

echo
echo "Key written to: ${KEY_OUT}"
echo "NEXT: Share the spreadsheet (SHEETS_SPREADSHEET_ID) with VIEWER access to:"
echo "      ${SA_EMAIL}"
echo "Then set GOOGLE_APPLICATION_CREDENTIALS=${KEY_OUT} in .env"

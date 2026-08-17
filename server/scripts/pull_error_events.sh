#!/usr/bin/env bash
# Pull PG error_events from the 5.0 server to local Mac/Ubuntu for offline review.
#
# Preferred: HTTP export (after server deploys GET /api/v1/ops/errors/export).
# Fallback:  gcloud ssh + psql on lukice-wa-bridge (no server code change needed).
#
# Usage (Mac):
#   cd apps_script_5.0/server
#   cp .env.example .env   # fill GAS_SERVER_SHARED_SECRET + SERVER_PUBLIC_URL
#   bash scripts/pull_error_events.sh
#
# Ubuntu (same; point SERVER_PUBLIC_URL at VM, e.g. http://34.143.144.52:8090):
#   bash scripts/pull_error_events.sh
#
# Env overrides:
#   SERVER_PUBLIC_URL   default from .env or http://34.143.144.52:8090
#   OUT_DIR             default ../logs/error_events
#   DAYS=14 LIMIT=200   query window
#   USE_SSH=1           skip HTTP, psql via gcloud ssh only
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKSPACE="$(cd "$ROOT/.." && pwd)"
OUT_DIR="${OUT_DIR:-$WORKSPACE/logs/error_events}"
ENV_FILE="${ENV_FILE:-$ROOT/.env}"
DAYS="${DAYS:-14}"
LIMIT="${LIMIT:-200}"
VM="${VM:-lukice-wa-bridge}"
ZONE="${ZONE:-asia-southeast1-b}"
DEFAULT_URL="${SERVER_PUBLIC_URL:-http://34.143.144.52:8090}"

read_env() {
  local key="$1"
  if [[ -f "$ENV_FILE" ]]; then
    grep -E "^${key}=" "$ENV_FILE" | tail -1 | cut -d= -f2- | sed 's/^["'\'' ]//; s/["'\'' ]$//'
  fi
}

SECRET="$(read_env GAS_SERVER_SHARED_SECRET || true)"
URL="$(read_env SERVER_PUBLIC_URL || true)"
URL="${URL:-$DEFAULT_URL}"
URL="${URL%/}"

mkdir -p "$OUT_DIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
JSON_OUT="$OUT_DIR/latest.json"
MD_OUT="$OUT_DIR/summary.md"
ARCHIVE="$OUT_DIR/snapshot_${STAMP}.json"

pull_via_http() {
  if [[ -z "$SECRET" ]]; then
    echo "HTTP pull skipped: GAS_SERVER_SHARED_SECRET missing in $ENV_FILE" >&2
    return 1
  fi
  local tmp
  tmp="$(mktemp)"
  if ! curl -fsS -m 60 \
    -H "X-Lukice-Server-Secret: $SECRET" \
    "${URL}/api/v1/ops/errors/export?days=${DAYS}&limit=${LIMIT}" \
    -o "$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  cp "$tmp" "$JSON_OUT"
  cp "$tmp" "$ARCHIVE"
  rm -f "$tmp"
  echo "HTTP export OK → $JSON_OUT"
  return 0
}

pull_via_ssh() {
  echo "SSH/psql fallback → $VM ($ZONE) ..."
  gcloud compute ssh "$VM" --zone "$ZONE" --command "
    set -e
    export \$(grep -E '^DATABASE_URL=' /opt/lukice/server/.env | xargs)
    psql \"\$DATABASE_URL\" -v ON_ERROR_STOP=1 -At -c \"
      SELECT json_build_object(
        'ok', true,
        'generatedAt', to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD\\\"T\\\"HH24:MI:SS\\\"Z\\\"'),
        'windowDays', ${DAYS},
        'recentLimit', ${LIMIT},
        'source', 'ssh_psql',
        'summary', (
          SELECT COALESCE(json_agg(row_to_json(t)), '[]'::json)
          FROM (
            SELECT COALESCE(code,'?') AS code,
                   LEFT(COALESCE(message,''),120) AS msg,
                   COUNT(*)::int AS n
            FROM error_events
            WHERE at > NOW() - interval '${DAYS} days'
            GROUP BY 1,2
            ORDER BY n DESC
            LIMIT 40
          ) t
        ),
        'recent', (
          SELECT COALESCE(json_agg(row_to_json(t)), '[]'::json)
          FROM (
            SELECT id, at, source, level, owner_user_id, device_id, app_version, code, message
            FROM error_events
            WHERE at > NOW() - interval '${DAYS} days'
            ORDER BY at DESC
            LIMIT ${LIMIT}
          ) t
        )
      );
    \"
  " > "$JSON_OUT"
  cp "$JSON_OUT" "$ARCHIVE"
  echo "SSH export OK → $JSON_OUT"
}

write_summary_md() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "jq not found; summary.md skipped (install jq or read latest.json)" >&2
    return 0
  fi
  {
    echo "# Error events snapshot"
    echo
    echo "- Generated: $(jq -r '.generatedAt // "?"' "$JSON_OUT")"
    echo "- Window: $(jq -r '.windowDays // "?"' "$JSON_OUT") days"
    echo "- GAS errors (24h): $(jq -r '.gasErrors24h // "n/a"' "$JSON_OUT")"
    echo "- Source: $(jq -r '.source // "http_export"' "$JSON_OUT")"
    echo
    echo "## Top codes (by count)"
    echo
    echo '| code | n | message |'
    echo '|------|---|---------|'
    jq -r '.summary[]? | "| \(.code) | \(.n) | \(.msg | gsub("\\|"; "/")) |"' "$JSON_OUT"
    echo
    echo "## Recent (newest first)"
    echo
    echo '| time | source | code | message |'
    echo '|------|--------|------|---------|'
    jq -r '.recent[]? | "| \(.at) | \(.source) | \(.code // "?") | \(.message | .[0:80] | gsub("\\|"; "/")) |"' "$JSON_OUT" | head -40
  } > "$MD_OUT"
  echo "Summary → $MD_OUT"
}

if [[ "${USE_SSH:-0}" == "1" ]]; then
  pull_via_ssh
else
  pull_via_http || pull_via_ssh
fi

write_summary_md
echo "Done. Open: $MD_OUT"

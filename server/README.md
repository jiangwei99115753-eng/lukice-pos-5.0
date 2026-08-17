# Lukice POS 5.0 Server

Standalone Node.js + PostgreSQL backend for the 5.0 architecture:

- Reads app data from Google Sheets (source of truth) into PostgreSQL (`sheets/ingest`).
- Serves the POS management app (reports, accounts, error console) over a REST API.
- Forwards privileged mutations to Apps Script (`gas/adminClient`), which re-verifies a shared secret before writing the Sheet.
- Sends WhatsApp via the existing Compute Engine bridge (default OFF), with an outbox + retry and error rollup alerts.

Merchant apps keep writing directly to the Sheet (unchanged from 4.0). The server never holds password secrets; login is delegated to Apps Script.

## Architecture

```
Merchant app ──write──> Google Sheets <──read (ingest)── Server(PG)
                              ^                              │
Apps Script(admin) ──write───┘        Management app ──REST─┘
                              ▲                              │
                              └──── server admin actions ────┘ (shared secret)
```

## Layout

- `src/core` — config, logger, HttpError
- `src/db` — pg pool + SQL migration runner (`db/migrations/*.sql`)
- `src/sheets` — Sheets API client, cell mappers, ingest upserts
- `src/gas` — server → Apps Script admin bridge
- `src/wa` — WA gateway client, outbox worker, error alerts
- `src/auth` — admin session issue/verify
- `src/middleware` — auth, idempotency, error handling
- `src/api` — REST routers (health, auth, reports, accounts, admin, errors)
- `src/scheduler.ts` — periodic ingest / outbox / alerts / session purge

## Local development

Requires Docker (for Postgres) or a reachable `DATABASE_URL`.

```bash
cp .env.example .env          # fill in DATABASE_URL, Sheets creds, GAS URL/secret
docker compose up -d db       # or point DATABASE_URL at any Postgres 14+
npm install
npm run migrate:dev           # apply db/migrations
npm run dev                   # tsx watch on :8090
npm test                      # unit tests (pure, no DB)
```

Health: `GET /healthz`, readiness + sync status: `GET /readyz`.

## Deploy (VM)

1. Create the Sheets service account and share the spreadsheet (viewer):

   ```bash
   PROJECT=deft-idiom-361411 ./scripts/create_service_account.sh
   ```

2. Provision a VM (recommended: dedicated, not the WA bridge):

   ```bash
   gcloud compute instances create lukice-pos-server \
     --zone=asia-southeast1-b --machine-type=e2-small \
     --image-family=debian-12 --image-project=debian-cloud
   ```

3. Deploy with docker compose:

   ```bash
   VM=lukice-pos-server ZONE=asia-southeast1-b ./scripts/deploy_vm.sh
   # then copy .env + secrets/sheets-sa.json to the VM (see script output)
   ```

## API summary

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| GET | `/healthz` `/readyz` | none | liveness / readiness + sync status |
| GET | `/api/v1/wa/status` | whatsapp | CE bridge `/health`（超管号） |
| GET | `/api/v1/wa/qr` | whatsapp | CE bridge `/qr`（data URL 或 already linked） |
| POST | `/api/v1/login` | none | admin login (delegates to GAS `adminVerify`) |
| POST | `/api/v1/logout` | admin | revoke session |
| GET | `/api/v1/me` | admin | current identity |
| GET | `/api/v1/reports/sales-summary` | admin | sales rollup by company |
| GET | `/api/v1/reports/expense-summary` | admin | expense rollup |
| GET | `/api/v1/reports/fx-summary` | admin | FX rollup |
| GET | `/api/v1/accounts` | admin/accountant | company members |
| GET | `/api/v1/accounts/:id/devices` | admin/accountant | member devices |
| POST | `/api/v1/admin/action` | admin (role-gated) | privileged action → GAS (idempotent) |
| POST | `/api/v1/admin/sync` | super | manual sheet ingest |
| POST | `/api/v1/errors` | none | client/gas error telemetry |
| GET | `/api/v1/errors` | admin | recent errors |

## Test mode (super admin)

Super admins may log in with `testMode: true`. Their session is flagged
`test_mode`, admin actions forward `isTest`, and reports return only
`is_test = true` rows — production data and reports are unaffected.

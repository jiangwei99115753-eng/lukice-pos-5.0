-- Server-owned daily/monthly WA report scheduler (replaces CE reading Sheet).
-- Dedupes one run per kind+date_key so ticks during the send hour do not double-queue.

CREATE TABLE IF NOT EXISTS wa_report_runs (
  id           BIGSERIAL PRIMARY KEY,
  kind         TEXT NOT NULL,
  date_key     TEXT NOT NULL,
  hour         INTEGER NOT NULL,
  time_zone    TEXT NOT NULL,
  started_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at  TIMESTAMPTZ,
  status       TEXT NOT NULL DEFAULT 'running',
  result_json  JSONB,
  UNIQUE (kind, date_key)
);

CREATE INDEX IF NOT EXISTS idx_wa_report_runs_started ON wa_report_runs (started_at DESC);

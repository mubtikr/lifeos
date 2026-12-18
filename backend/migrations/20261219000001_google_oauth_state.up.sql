-- T-P4-01: single-use Google OAuth state store + connection status metadata.
-- Expand-only migration: two brand-new tables, no existing column changes and
-- no backfill required.

CREATE TABLE IF NOT EXISTS google_oauth_states (
  state_hash TEXT PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  consumed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_google_oauth_states_expires
  ON google_oauth_states (expires_at);
CREATE INDEX IF NOT EXISTS idx_google_oauth_states_user_expires
  ON google_oauth_states (user_id, expires_at DESC);

CREATE TABLE IF NOT EXISTS google_calendar_connections (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  email TEXT,
  calendar_id TEXT,
  connected_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_sync_at TIMESTAMPTZ,
  last_error TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_google_calendar_connections_user_updated
  ON google_calendar_connections (user_id, updated_at DESC);

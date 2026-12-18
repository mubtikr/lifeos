-- T-API-01: devices windows platform, synced account preferences, export jobs
-- and unified quick captures.

DO $$
DECLARE
  constraint_name TEXT;
BEGIN
  FOR constraint_name IN
    SELECT c.conname
    FROM pg_constraint c
    JOIN pg_class t ON t.oid = c.conrelid
    WHERE t.relname = 'devices'
      AND c.contype = 'c'
      AND pg_get_constraintdef(c.oid) LIKE '%platform%'
  LOOP
    EXECUTE format('ALTER TABLE devices DROP CONSTRAINT %I', constraint_name);
  END LOOP;
  ALTER TABLE devices
    ADD CONSTRAINT devices_platform_check
    CHECK (platform IN ('ios', 'macos', 'android', 'windows'));
END $$;

CREATE TABLE IF NOT EXISTS account_preferences (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  theme_mode TEXT NOT NULL DEFAULT 'system'
    CHECK (theme_mode IN ('system', 'light', 'dark')),
  locale TEXT,
  notifications JSONB NOT NULL DEFAULT '{}'::jsonb,
  grace_mode JSONB,
  distraction_blocker_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_account_preferences_user_updated
  ON account_preferences (user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS export_jobs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status TEXT NOT NULL CHECK (status IN ('queued', 'processing', 'ready', 'failed')),
  format TEXT NOT NULL DEFAULT 'json' CHECK (format IN ('json')),
  schema_version INTEGER NOT NULL DEFAULT 1,
  payload JSONB,
  size_bytes BIGINT,
  generated_at TIMESTAMPTZ,
  error_code TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_export_jobs_user_created
  ON export_jobs (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS quick_captures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind TEXT NOT NULL CHECK (kind IN ('expense', 'task', 'idea', 'book_quote')),
  payload JSONB NOT NULL,
  client_event_id TEXT NOT NULL,
  idempotency_key TEXT NOT NULL,
  captured_at TIMESTAMPTZ NOT NULL,
  source TEXT,
  status TEXT NOT NULL CHECK (status IN ('accepted', 'created', 'queued', 'failed')),
  target_type TEXT,
  target_id UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, idempotency_key),
  UNIQUE (user_id, client_event_id)
);
CREATE INDEX IF NOT EXISTS idx_quick_captures_user_created
  ON quick_captures (user_id, created_at DESC);

-- Settings / Focus grace mode persists on the account row (nullable until).
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS grace_mode_until TIMESTAMPTZ;

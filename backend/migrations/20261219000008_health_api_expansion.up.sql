-- T-API-03 Health backend expansion: readiness upsert persistence, one log
-- per habit/day, habit archiving, reminders config and wearable ingest tokens.

ALTER TABLE daily_readiness
    ADD COLUMN IF NOT EXISTS sleep_hours DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS computed_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

DELETE FROM daily_readiness a
    USING daily_readiness b
    WHERE a.user_id = b.user_id
      AND a.date = b.date
      AND (a.updated_at, a.id) < (b.updated_at, b.id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_daily_readiness_user_date
    ON daily_readiness (user_id, date);

ALTER TABLE habit_logs
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

DELETE FROM habit_logs a
    USING habit_logs b
    WHERE a.user_id = b.user_id
      AND a.habit_id = b.habit_id
      AND a.date = b.date
      AND (a.created_at, a.id) < (b.created_at, b.id);

CREATE UNIQUE INDEX IF NOT EXISTS uq_habit_logs_user_habit_date
    ON habit_logs (user_id, habit_id, date);

ALTER TABLE habits
    ADD COLUMN IF NOT EXISTS archived_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS health_reminders (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    config JSONB NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_health_reminders_user_updated
    ON health_reminders (user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS wearable_ingest_tokens (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash TEXT NOT NULL UNIQUE,
    token_prefix TEXT NOT NULL,
    label TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_used_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_wearable_ingest_tokens_user
    ON wearable_ingest_tokens (user_id, created_at DESC);

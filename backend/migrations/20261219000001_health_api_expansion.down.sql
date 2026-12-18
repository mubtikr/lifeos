DROP INDEX IF EXISTS idx_wearable_ingest_tokens_user;
DROP TABLE IF EXISTS wearable_ingest_tokens;
DROP TABLE IF EXISTS health_reminders;
ALTER TABLE habits DROP COLUMN IF EXISTS archived_at;
DROP INDEX IF EXISTS uq_habit_logs_user_habit_date;
ALTER TABLE habit_logs DROP COLUMN IF EXISTS updated_at;
DROP INDEX IF EXISTS uq_daily_readiness_user_date;
ALTER TABLE daily_readiness
    DROP COLUMN IF EXISTS computed_at,
    DROP COLUMN IF EXISTS sleep_hours;

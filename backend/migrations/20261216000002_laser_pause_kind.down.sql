DROP INDEX IF EXISTS idx_laser_sessions_prayer_resume;
ALTER TABLE laser_sessions DROP COLUMN IF EXISTS pause_kind;

-- TASK-107: provenance of a Laser pause (expand-only, nullable).
-- NULL = legacy/complete rows; 'user' = manual pause; 'prayer' = clean
-- Adhan auto-pause (never a bypass penalty); 'system' = server-side pause.
ALTER TABLE laser_sessions
  ADD COLUMN IF NOT EXISTS pause_kind TEXT NULL
  CHECK (pause_kind IS NULL OR pause_kind IN ('user', 'prayer', 'system'));

CREATE INDEX IF NOT EXISTS idx_laser_sessions_prayer_resume
  ON laser_sessions (user_id, ended_at)
  WHERE pause_kind = 'prayer';

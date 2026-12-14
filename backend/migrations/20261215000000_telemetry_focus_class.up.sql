-- TASK-106: constrain passive-telemetry focus classes, key Laser toggles and
-- guarantee at most one active Laser session per user.
--
-- Expand-only migration on Module 2 tables created by
-- 20260101000004_module2_time_focus. The tables are pre-launch, so the
-- backfill is a default-valued no-op; it runs BEFORE the CHECK so existing
-- rows can never make the constraint fail.

-- Backfill first (NULL and legacy values become the unclassified bucket).
UPDATE activity_sessions
  SET focus_class = 'other'
  WHERE focus_class IS NULL
     OR focus_class NOT IN ('deep_work', 'work_maintenance', 'drift', 'other');

ALTER TABLE activity_sessions
  ADD CONSTRAINT activity_sessions_focus_class_check
  CHECK (focus_class IS NOT NULL AND focus_class IN ('deep_work', 'work_maintenance', 'drift', 'other'));

-- The start toggle key stays immutable; a pause records its own key so both
-- Idempotency-Keys can be replayed without creating new sessions.
ALTER TABLE laser_sessions
  ADD COLUMN client_event_id TEXT,
  ADD COLUMN paused_by_client_event_id TEXT;

CREATE UNIQUE INDEX uq_laser_sessions_user_client_event
  ON laser_sessions (user_id, client_event_id)
  WHERE client_event_id IS NOT NULL;

CREATE UNIQUE INDEX uq_laser_sessions_user_paused_event
  ON laser_sessions (user_id, paused_by_client_event_id)
  WHERE paused_by_client_event_id IS NOT NULL;

-- At most one active session per user (Doc 02 §2.2 Laser Mode).
CREATE UNIQUE INDEX uq_laser_sessions_user_active
  ON laser_sessions (user_id)
  WHERE ended_at IS NULL;

-- TASK-106 down migration: exact schema reverse of the expand migration.
--
-- The up migration's data backfill (`focus_class IS NULL → 'other'`) is
-- intentionally not reversed: the pre-launch tables had no non-conforming
-- rows, and restoring NULLs would only re-introduce the invalid state.

DROP INDEX IF EXISTS uq_laser_sessions_user_active;
DROP INDEX IF EXISTS uq_laser_sessions_user_paused_event;
DROP INDEX IF EXISTS uq_laser_sessions_user_client_event;

ALTER TABLE laser_sessions
  DROP COLUMN IF EXISTS paused_by_client_event_id,
  DROP COLUMN IF EXISTS client_event_id;

ALTER TABLE activity_sessions DROP CONSTRAINT IF EXISTS activity_sessions_focus_class_check;

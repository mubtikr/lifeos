-- TASK-103A down migration: exact reverse of the expand migration.

DROP INDEX IF EXISTS uq_memory_anchors_user_date;
DROP INDEX IF EXISTS uq_memory_anchors_user_client_event;
DROP INDEX IF EXISTS uq_daily_highlights_user_client_event;
DROP INDEX IF EXISTS uq_daily_highlights_user_date;

ALTER TABLE memory_anchors DROP CONSTRAINT IF EXISTS memory_anchors_ratings_check;
ALTER TABLE memory_anchors
  DROP COLUMN IF EXISTS version,
  DROP COLUMN IF EXISTS updated_at,
  DROP COLUMN IF EXISTS client_event_id;

ALTER TABLE daily_highlights ALTER COLUMN status DROP DEFAULT;
ALTER TABLE daily_highlights DROP CONSTRAINT IF EXISTS daily_highlights_status_check;
ALTER TABLE daily_highlights
  DROP COLUMN IF EXISTS completed_at,
  DROP COLUMN IF EXISTS version,
  DROP COLUMN IF EXISTS client_event_id;

-- TASK-103A: Daily Highlight + Memory Strip write/conflict columns.
--
-- Expand-only migration on Module 2 tables created by
-- 20260101000004_module2_time_focus. The tables are pre-launch, so the
-- backfill is a default-valued no-op; the unique indexes then become the
-- enforcement point for "one Highlight per day" and idempotent capture.

ALTER TABLE daily_highlights
  ADD COLUMN client_event_id TEXT,
  ADD COLUMN version BIGINT NOT NULL DEFAULT 1,
  ADD COLUMN completed_at TIMESTAMPTZ;

ALTER TABLE daily_highlights
  ADD CONSTRAINT daily_highlights_status_check CHECK (status IN ('locked', 'completed'));

ALTER TABLE daily_highlights ALTER COLUMN status SET DEFAULT 'locked';

UPDATE daily_highlights SET status = 'locked' WHERE status = '';

ALTER TABLE memory_anchors
  ADD COLUMN client_event_id TEXT NOT NULL DEFAULT gen_random_uuid()::text,
  ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  ADD COLUMN version BIGINT NOT NULL DEFAULT 1;

ALTER TABLE memory_anchors
  ADD CONSTRAINT memory_anchors_ratings_check CHECK (
    (energy_rating IS NULL OR energy_rating BETWEEN 1 AND 5)
    AND (focus_rating IS NULL OR focus_rating BETWEEN 1 AND 5)
  );

CREATE UNIQUE INDEX uq_daily_highlights_user_date
  ON daily_highlights (user_id, date);
CREATE UNIQUE INDEX uq_daily_highlights_user_client_event
  ON daily_highlights (user_id, client_event_id)
  WHERE client_event_id IS NOT NULL;
CREATE UNIQUE INDEX uq_memory_anchors_user_client_event
  ON memory_anchors (user_id, client_event_id);
CREATE UNIQUE INDEX uq_memory_anchors_user_date
  ON memory_anchors (user_id, date);

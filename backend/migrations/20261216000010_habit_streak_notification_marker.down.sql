-- Revert the TASK-303A missed-consecutive notification marker.
ALTER TABLE habits
  DROP COLUMN IF EXISTS missed_streak_notified_on;

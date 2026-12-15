-- TASK-303A: durable idempotency marker for `habit.missed_consecutive` so the
-- daily silent-miss scan is restart-safe, multi-instance safe and can catch up
-- after downtime (Doc 04 §8 anti-nagging; Doc 07 §2 habits ownership).
ALTER TABLE habits
  ADD COLUMN IF NOT EXISTS missed_streak_notified_on DATE;

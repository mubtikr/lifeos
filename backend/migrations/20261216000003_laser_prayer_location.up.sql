-- TASK-107 review fix: store the opt-in prayer location on the
-- `prayer_auto_pause` rule row so the background job can compute Adhan
-- without any foreground client. Expand-only, nullable.
ALTER TABLE calendar_auto_rules
  ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION NULL,
  ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION NULL,
  ADD COLUMN IF NOT EXISTS utc_offset_seconds INTEGER NULL;

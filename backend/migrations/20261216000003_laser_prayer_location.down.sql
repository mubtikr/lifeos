ALTER TABLE calendar_auto_rules
  DROP COLUMN IF EXISTS utc_offset_seconds,
  DROP COLUMN IF EXISTS longitude,
  DROP COLUMN IF EXISTS latitude;

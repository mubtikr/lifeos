DROP INDEX IF EXISTS idx_quick_captures_user_created;
DROP TABLE IF EXISTS quick_captures;
DROP INDEX IF EXISTS idx_export_jobs_user_created;
DROP TABLE IF EXISTS export_jobs;
DROP TABLE IF EXISTS account_preferences;

ALTER TABLE devices DROP CONSTRAINT IF EXISTS devices_platform_check;
ALTER TABLE devices
  ADD CONSTRAINT devices_platform_check
  CHECK (platform IN ('ios', 'macos', 'android'));

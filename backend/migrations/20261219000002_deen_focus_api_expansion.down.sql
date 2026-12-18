DROP TABLE IF EXISTS laser_drift_settings;
DROP TABLE IF EXISTS laser_drift_events;
DROP TABLE IF EXISTS laser_bypass_events;
DROP INDEX IF EXISTS uq_relationship_interactions_client_event;
ALTER TABLE relationship_interactions DROP COLUMN IF EXISTS client_event_id;
DROP TABLE IF EXISTS zakat_profiles;
DROP TABLE IF EXISTS prayer_settings;

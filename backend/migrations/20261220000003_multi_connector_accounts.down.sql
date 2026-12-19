-- Reverts to one Google Calendar connection per user (keeps the newest row).
DELETE FROM google_calendar_connections a
 USING google_calendar_connections b
 WHERE a.user_id = b.user_id
   AND (a.updated_at, a.id) < (b.updated_at, b.id);

ALTER TABLE google_calendar_connections
  DROP CONSTRAINT IF EXISTS google_calendar_connections_pkey;

ALTER TABLE google_calendar_connections
  ADD CONSTRAINT google_calendar_connections_pkey PRIMARY KEY (user_id);

DROP INDEX IF EXISTS idx_google_calendar_connections_user_email;

ALTER TABLE google_calendar_connections
  DROP COLUMN IF EXISTS id;

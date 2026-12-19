-- Multi-connection support: allow several Google Calendar accounts per user.
-- The connection id becomes the stable per-connection identifier and matches
-- the encrypted mcp_servers registration row id (one registration per
-- connected Google account). Existing single-account rows are re-keyed to
-- their existing registration id when present.

ALTER TABLE google_calendar_connections
  ADD COLUMN IF NOT EXISTS id UUID;

UPDATE google_calendar_connections c
   SET id = (
     SELECT s.id
       FROM mcp_servers s
      WHERE s.user_id = c.user_id
        AND s.name LIKE 'google-calendar:%'
      ORDER BY s.created_at, s.id
      LIMIT 1
   )
 WHERE c.id IS NULL;

UPDATE google_calendar_connections
   SET id = gen_random_uuid()
 WHERE id IS NULL;

ALTER TABLE google_calendar_connections
  ALTER COLUMN id SET DEFAULT gen_random_uuid(),
  ALTER COLUMN id SET NOT NULL;

ALTER TABLE google_calendar_connections
  DROP CONSTRAINT IF EXISTS google_calendar_connections_pkey;

ALTER TABLE google_calendar_connections
  ADD CONSTRAINT google_calendar_connections_pkey PRIMARY KEY (id);

CREATE INDEX IF NOT EXISTS idx_google_calendar_connections_user_email
  ON google_calendar_connections (user_id, lower(email));

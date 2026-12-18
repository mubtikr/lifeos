-- Down migration for T-API-05 expand migration.

DROP TABLE IF EXISTS ai_briefings;

ALTER TABLE ai_weekly_reviews
  DROP COLUMN IF EXISTS generated_at;

ALTER TABLE calendar_proposals
  DROP COLUMN IF EXISTS conflict,
  DROP COLUMN IF EXISTS candidates,
  DROP COLUMN IF EXISTS source_title;

ALTER TABLE mcp_servers
  DROP COLUMN IF EXISTS last_synced_at,
  DROP COLUMN IF EXISTS last_error,
  DROP COLUMN IF EXISTS sync_state,
  DROP COLUMN IF EXISTS team_name,
  DROP COLUMN IF EXISTS display_name;

ALTER TABLE external_tasks
  DROP COLUMN IF EXISTS sync_state,
  DROP COLUMN IF EXISTS parent_id,
  DROP COLUMN IF EXISTS completed_at,
  DROP COLUMN IF EXISTS assignee_name,
  DROP COLUMN IF EXISTS description,
  DROP COLUMN IF EXISTS url,
  DROP COLUMN IF EXISTS priority,
  DROP COLUMN IF EXISTS list_name;

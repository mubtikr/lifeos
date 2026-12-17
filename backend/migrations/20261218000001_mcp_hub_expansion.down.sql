-- Down migration for TASK-504A expand migration.

DROP TABLE IF EXISTS mcp_tool_approvals;

ALTER TABLE mcp_servers
  DROP COLUMN IF EXISTS trusted_local;

ALTER TABLE mcp_servers
  DROP COLUMN IF EXISTS auth_config;

ALTER TABLE mcp_goal_bindings
  DROP COLUMN IF EXISTS habit_id;

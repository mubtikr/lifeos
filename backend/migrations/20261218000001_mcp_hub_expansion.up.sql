-- TASK-504A expand migration: Universal MCP Client Hub + Goal-Bound MCP Sensors.
--
-- Expand-only: brand-new table plus three nullable/defaulted columns on existing
-- tables. No existing column is rewritten, so there is no backfill step and the
-- contract step is N/A for this task (Doc 06 / Doc 07 §2).

ALTER TABLE mcp_goal_bindings
  ADD COLUMN IF NOT EXISTS habit_id UUID NULL REFERENCES habits(id) ON DELETE CASCADE;

ALTER TABLE mcp_servers
  ADD COLUMN IF NOT EXISTS auth_config JSONB NULL;

ALTER TABLE mcp_servers
  ADD COLUMN IF NOT EXISTS trusted_local BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS mcp_tool_approvals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  server_id UUID NOT NULL REFERENCES mcp_servers(id) ON DELETE CASCADE,
  tool_name TEXT NOT NULL,
  arguments_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'denied', 'expired')),
  result_json JSONB,
  decided_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_mcp_tool_approvals_user_status
  ON mcp_tool_approvals (user_id, status);
CREATE INDEX IF NOT EXISTS idx_mcp_tool_approvals_server
  ON mcp_tool_approvals (server_id);

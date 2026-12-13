CREATE TABLE laya_feedback_samples (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  schema_name TEXT NOT NULL, state_json JSONB NOT NULL, predicted_label TEXT, confirmed_label TEXT,
  used_in_training BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_laya_feedback_samples_user_used ON laya_feedback_samples (user_id, used_in_training);

CREATE TABLE memory_core_blocks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  content_md TEXT NOT NULL, token_count INTEGER NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_memory_core_blocks_user_created ON memory_core_blocks (user_id, created_at);

CREATE TABLE memory_facts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pillar_key TEXT, fact_text TEXT NOT NULL,
  tsv TSVECTOR GENERATED ALWAYS AS (to_tsvector('simple', fact_text)) STORED,
  embedding VECTOR(1024), importance NUMERIC(4,3),
  valid_from TIMESTAMPTZ NOT NULL DEFAULT NOW(), valid_until TIMESTAMPTZ,
  superseded_by UUID REFERENCES memory_facts(id) ON DELETE SET NULL,
  source_modality TEXT, source_device_id UUID REFERENCES devices(id) ON DELETE SET NULL,
  participants TEXT[] NOT NULL DEFAULT '{}', raw_media_purged_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_memory_facts_user_created ON memory_facts (user_id, created_at);
CREATE INDEX idx_memory_facts_user_pillar ON memory_facts (user_id, pillar_key);
CREATE INDEX idx_memory_facts_user_valid ON memory_facts (user_id, valid_until);
CREATE INDEX idx_memory_facts_tsv ON memory_facts USING gin (tsv);
CREATE INDEX idx_memory_facts_embedding ON memory_facts USING hnsw (embedding vector_cosine_ops);

CREATE TABLE memory_edges (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  from_fact_id UUID NOT NULL REFERENCES memory_facts(id) ON DELETE CASCADE,
  to_fact_id UUID NOT NULL REFERENCES memory_facts(id) ON DELETE CASCADE, relation_type TEXT NOT NULL,
  valid_from TIMESTAMPTZ NOT NULL DEFAULT NOW(), valid_until TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_memory_edges_user_from ON memory_edges (user_id, from_fact_id);
CREATE INDEX idx_memory_edges_user_to ON memory_edges (user_id, to_fact_id);

CREATE TABLE memory_episodes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  period_start TIMESTAMPTZ NOT NULL, period_end TIMESTAMPTZ NOT NULL,
  summary_text TEXT NOT NULL, source_modality TEXT, embedding VECTOR(1024),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_memory_episodes_user_period ON memory_episodes (user_id, period_start);
CREATE INDEX idx_memory_episodes_embedding ON memory_episodes USING hnsw (embedding vector_cosine_ops);

CREATE TABLE mcp_servers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL, transport TEXT NOT NULL CHECK (transport IN ('streamable_http', 'mac_stdio')),
  endpoint_or_cmd TEXT, auth_encrypted BYTEA, subscriptions_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_mcp_servers_user_name ON mcp_servers (user_id, name);

CREATE TABLE mcp_tools_cache (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  server_id UUID NOT NULL REFERENCES mcp_servers(id) ON DELETE CASCADE,
  tool_name TEXT NOT NULL, description TEXT, input_schema JSONB, read_only_hint BOOLEAN NOT NULL DEFAULT FALSE,
  embedding VECTOR(1024), created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE (server_id, tool_name)
);
CREATE INDEX idx_mcp_tools_cache_user_server ON mcp_tools_cache (user_id, server_id);
CREATE INDEX idx_mcp_tools_cache_embedding ON mcp_tools_cache USING hnsw (embedding vector_cosine_ops);

CREATE TABLE mcp_goal_bindings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  goal_id UUID NOT NULL REFERENCES goals(id) ON DELETE CASCADE, server_id UUID NOT NULL REFERENCES mcp_servers(id) ON DELETE CASCADE,
  metric_tool TEXT NOT NULL, jsonpath_expr TEXT, analysis_tools TEXT[] NOT NULL DEFAULT '{}', poll_interval_min INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_mcp_goal_bindings_user_goal ON mcp_goal_bindings (user_id, goal_id);
CREATE INDEX idx_mcp_goal_bindings_server ON mcp_goal_bindings (server_id);

CREATE TABLE mcp_metric_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  binding_id UUID NOT NULL REFERENCES mcp_goal_bindings(id) ON DELETE CASCADE,
  recorded_at TIMESTAMPTZ NOT NULL, metric_value NUMERIC(18,4) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_mcp_metric_snapshots_user_recorded ON mcp_metric_snapshots (user_id, recorded_at);
CREATE INDEX idx_mcp_metric_snapshots_binding ON mcp_metric_snapshots (binding_id);

CREATE TABLE external_tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  connector_id UUID REFERENCES mcp_servers(id) ON DELETE CASCADE,
  workspace_tag TEXT, external_id TEXT NOT NULL, pillar_key TEXT, title TEXT NOT NULL, due_at TIMESTAMPTZ, status TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_external_tasks_user_status ON external_tasks (user_id, status);
CREATE INDEX idx_external_tasks_connector ON external_tasks (connector_id);

CREATE TABLE sensory_devices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_name TEXT NOT NULL, modality TEXT NOT NULL, mute_schedules JSONB NOT NULL DEFAULT '[]'::jsonb, status TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_sensory_devices_user_modality ON sensory_devices (user_id, modality);

CREATE TABLE ambient_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_id UUID NOT NULL REFERENCES sensory_devices(id) ON DELETE CASCADE,
  started_at TIMESTAMPTZ NOT NULL, ended_at TIMESTAMPTZ, raw_purged_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_ambient_sessions_user_started ON ambient_sessions (user_id, started_at);
CREATE INDEX idx_ambient_sessions_device ON ambient_sessions (device_id);

CREATE TABLE meeting_transcripts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  session_id UUID NOT NULL REFERENCES ambient_sessions(id) ON DELETE CASCADE,
  summary_json JSONB, participants TEXT[] NOT NULL DEFAULT '{}', created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_meeting_transcripts_user_session ON meeting_transcripts (user_id, session_id);

CREATE TABLE speaker_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  relationship_id UUID REFERENCES relationships(id) ON DELETE SET NULL,
  local_voiceprint_encrypted BYTEA, opt_in_consent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_speaker_profiles_user_relationship ON speaker_profiles (user_id, relationship_id);

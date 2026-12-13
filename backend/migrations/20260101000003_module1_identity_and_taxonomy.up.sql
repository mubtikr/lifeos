-- Module 1 Identity + Module 5 taxonomy (life_categories is created here because goals FK into it).
CREATE TABLE life_pillars (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pillar_key TEXT NOT NULL, weekly_floor_target JSONB NOT NULL DEFAULT '{}'::jsonb, current_floor_status TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, pillar_key)
);

CREATE TABLE identity_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  anti_vision_narrative TEXT, anti_vision_vector VECTOR(1024), vision_3yr JSONB, identity_statements TEXT[],
  active_season_name TEXT, season_weights JSONB, chronotype_preset TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_identity_profiles_user_season ON identity_profiles (user_id, active_season_name);
CREATE INDEX idx_identity_profiles_anti_vision ON identity_profiles USING hnsw (anti_vision_vector vector_cosine_ops);

CREATE TABLE life_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pillar_id UUID NOT NULL REFERENCES life_pillars(id) ON DELETE CASCADE,
  parent_category_id UUID REFERENCES life_categories(id) ON DELETE CASCADE,
  name TEXT NOT NULL, slug TEXT NOT NULL, icon_key TEXT, color_override_hex TEXT, is_pinned_hub BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, slug)
);
CREATE INDEX idx_life_categories_user_pillar ON life_categories (user_id, pillar_id);
CREATE INDEX idx_life_categories_user_parent ON life_categories (user_id, parent_category_id);

CREATE TABLE entity_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  entity_type TEXT NOT NULL CHECK (entity_type IN ('knowledge_item', 'subscription', 'transaction', 'habit', 'goal', 'external_task', 'memory_fact')),
  entity_id UUID NOT NULL, category_id UUID NOT NULL REFERENCES life_categories(id) ON DELETE CASCADE,
  is_primary BOOLEAN NOT NULL DEFAULT FALSE, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, entity_type, entity_id, category_id)
);
CREATE INDEX idx_entity_categories_user_entity ON entity_categories (user_id, entity_type, entity_id);
CREATE INDEX idx_entity_categories_user_category ON entity_categories (user_id, category_id);

CREATE TABLE goals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  parent_id UUID REFERENCES goals(id) ON DELETE CASCADE, pillar_id UUID NOT NULL REFERENCES life_pillars(id) ON DELETE CASCADE,
  hierarchy_level SMALLINT NOT NULL DEFAULT 0, title TEXT NOT NULL,
  metric_target NUMERIC(18,4), metric_current NUMERIC(18,4),
  metric_source_type TEXT NOT NULL DEFAULT 'manual' CHECK (metric_source_type IN ('manual', 'internal_module', 'mcp_tool')),
  mcp_binding_id UUID, primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_goals_user_pillar ON goals (user_id, pillar_id);
CREATE INDEX idx_goals_user_parent ON goals (user_id, parent_id);
CREATE INDEX idx_goals_user_category ON goals (user_id, primary_category_id);

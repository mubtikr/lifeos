CREATE TABLE knowledge_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  item_type TEXT NOT NULL, title TEXT NOT NULL, topics TEXT[] NOT NULL DEFAULT '{}',
  progress_pct NUMERIC(5,2) NOT NULL DEFAULT 0, goal_relevance_score NUMERIC(5,4), embedding VECTOR(1024),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_knowledge_items_user_type ON knowledge_items (user_id, item_type);
CREATE INDEX idx_knowledge_items_user_category ON knowledge_items (user_id, primary_category_id);
CREATE INDEX idx_knowledge_items_embedding ON knowledge_items USING hnsw (embedding vector_cosine_ops);

CREATE TABLE knowledge_experiments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  knowledge_item_id UUID NOT NULL REFERENCES knowledge_items(id) ON DELETE CASCADE,
  experiment_type TEXT NOT NULL, linked_entity_id UUID, status TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_knowledge_experiments_user_status ON knowledge_experiments (user_id, status);
CREATE INDEX idx_knowledge_experiments_item ON knowledge_experiments (knowledge_item_id);

CREATE TABLE knowledge_chunks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  knowledge_item_id UUID NOT NULL REFERENCES knowledge_items(id) ON DELETE CASCADE, content TEXT NOT NULL,
  tsv TSVECTOR GENERATED ALWAYS AS (to_tsvector('simple', content)) STORED, embedding VECTOR(1024),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_knowledge_chunks_user_item ON knowledge_chunks (user_id, knowledge_item_id);
CREATE INDEX idx_knowledge_chunks_tsv ON knowledge_chunks USING gin (tsv);
CREATE INDEX idx_knowledge_chunks_embedding ON knowledge_chunks USING hnsw (embedding vector_cosine_ops);

CREATE TABLE subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  provider_name TEXT NOT NULL, cost NUMERIC(18,4) NOT NULL DEFAULT 0, currency CHAR(3) NOT NULL DEFAULT 'EGP',
  billing_cycle TEXT NOT NULL, next_renewal_date DATE, last_30d_usage_min NUMERIC(10,2), active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_subscriptions_user_active ON subscriptions (user_id, active);
CREATE INDEX idx_subscriptions_user_category ON subscriptions (user_id, primary_category_id);
CREATE INDEX idx_subscriptions_user_renewal ON subscriptions (user_id, next_renewal_date);

CREATE TABLE subscription_catalog_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  subscription_id UUID NOT NULL REFERENCES subscriptions(id) ON DELETE CASCADE,
  course_title TEXT NOT NULL, url TEXT, topics TEXT[] NOT NULL DEFAULT '{}', embedding VECTOR(1024),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_subscription_catalog_items_user_subscription ON subscription_catalog_items (user_id, subscription_id);
CREATE INDEX idx_subscription_catalog_items_embedding ON subscription_catalog_items USING hnsw (embedding vector_cosine_ops);

CREATE TABLE acquisition_recommendations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  query_topic TEXT NOT NULL, tier_resolved TEXT, free_option JSONB, paid_option JSONB, budget_ok BOOLEAN,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_acquisition_recommendations_user_topic ON acquisition_recommendations (user_id, query_topic);

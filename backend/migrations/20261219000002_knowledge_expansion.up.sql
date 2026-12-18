ALTER TABLE knowledge_items
  ADD COLUMN isbn TEXT,
  ADD COLUMN url TEXT,
  ADD COLUMN author TEXT,
  ADD COLUMN total_pages INTEGER CHECK (total_pages IS NULL OR total_pages > 0),
  ADD COLUMN estimated_hours NUMERIC(10,2) CHECK (estimated_hours IS NULL OR estimated_hours >= 0),
  ADD COLUMN cover_url TEXT,
  ADD COLUMN current_chapter TEXT;

CREATE INDEX idx_knowledge_items_user_updated ON knowledge_items (user_id, updated_at DESC, id DESC);
CREATE INDEX idx_knowledge_items_user_title ON knowledge_items (user_id, lower(title));

ALTER TABLE subscriptions
  ADD COLUMN provider_url TEXT,
  ADD COLUMN last_synced_at TIMESTAMPTZ,
  ADD COLUMN catalog_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (catalog_status IN ('pending', 'indexed', 'failed', 'empty')),
  ADD COLUMN catalog_indexed_at TIMESTAMPTZ,
  ADD COLUMN usage_source TEXT NOT NULL DEFAULT 'estimated'
    CHECK (usage_source IN ('estimated', 'telemetry'));

CREATE INDEX idx_subscriptions_user_created ON subscriptions (user_id, created_at DESC, id DESC);

ALTER TABLE subscription_catalog_items
  ADD COLUMN goal_relevance_score NUMERIC(5,4)
    CHECK (goal_relevance_score IS NULL OR (goal_relevance_score >= 0 AND goal_relevance_score <= 1)),
  ADD COLUMN duration_min INTEGER CHECK (duration_min IS NULL OR duration_min > 0),
  ADD COLUMN indexed_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

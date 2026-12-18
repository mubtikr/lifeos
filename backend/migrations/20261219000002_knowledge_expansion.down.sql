DROP INDEX IF EXISTS idx_subscriptions_user_created;
DROP INDEX IF EXISTS idx_knowledge_items_user_title;
DROP INDEX IF EXISTS idx_knowledge_items_user_updated;

ALTER TABLE subscription_catalog_items
  DROP COLUMN IF EXISTS indexed_at,
  DROP COLUMN IF EXISTS duration_min,
  DROP COLUMN IF EXISTS goal_relevance_score;

ALTER TABLE subscriptions
  DROP COLUMN IF EXISTS usage_source,
  DROP COLUMN IF EXISTS catalog_indexed_at,
  DROP COLUMN IF EXISTS catalog_status,
  DROP COLUMN IF EXISTS last_synced_at,
  DROP COLUMN IF EXISTS provider_url;

ALTER TABLE knowledge_items
  DROP COLUMN IF EXISTS current_chapter,
  DROP COLUMN IF EXISTS cover_url,
  DROP COLUMN IF EXISTS estimated_hours,
  DROP COLUMN IF EXISTS total_pages,
  DROP COLUMN IF EXISTS author,
  DROP COLUMN IF EXISTS url,
  DROP COLUMN IF EXISTS isbn;

-- TASK-404: System 2 quota ledger + off-peak Weekly Life Review store
-- (Doc 04 §3.1-24; Doc 07 §2 schema baseline).
-- Expand-only migration: two brand-new tables, no existing column changes and
-- no backfill required (backfill/switch/contract are N/A).

CREATE TABLE IF NOT EXISTS ai_quota_usage (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  purpose TEXT NOT NULL CHECK (purpose IN ('interactive', 'weekly_review', 'escalation')),
  model TEXT NOT NULL,
  tokens_in INTEGER NOT NULL DEFAULT 0,
  tokens_out INTEGER NOT NULL DEFAULT 0,
  cost_decimal NUMERIC(18,4) NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_ai_quota_usage_user_created ON ai_quota_usage (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS ai_weekly_reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  week_start DATE NOT NULL,
  payload JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, week_start)
);
CREATE INDEX IF NOT EXISTS idx_ai_weekly_reviews_user_week ON ai_weekly_reviews (user_id, week_start DESC);

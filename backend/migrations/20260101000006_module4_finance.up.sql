CREATE TABLE accounts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL, account_type TEXT NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'EGP', balance NUMERIC(18,4) NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_accounts_user_type ON accounts (user_id, account_type);

CREATE TABLE assets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  asset_class TEXT NOT NULL, make TEXT, model TEXT, year SMALLINT, metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  purchase_price NUMERIC(18,4), liquidity_tier TEXT, asset_behavior TEXT,
  market_value_low NUMERIC(18,4), market_value_median NUMERIC(18,4), market_value_high NUMERIC(18,4), last_valued_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_assets_user_class ON assets (user_id, asset_class);

CREATE TABLE asset_valuations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  asset_id UUID NOT NULL REFERENCES assets(id) ON DELETE CASCADE, valued_at TIMESTAMPTZ NOT NULL,
  low NUMERIC(18,4), median NUMERIC(18,4), high NUMERIC(18,4), sample_count INTEGER,
  source_urls JSONB NOT NULL DEFAULT '[]'::jsonb, created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_asset_valuations_user_valued ON asset_valuations (user_id, valued_at);
CREATE INDEX idx_asset_valuations_asset ON asset_valuations (asset_id);

CREATE TABLE asset_maintenance_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  asset_id UUID NOT NULL REFERENCES assets(id) ON DELETE CASCADE, task_name TEXT NOT NULL,
  interval_km INTEGER, interval_days INTEGER, next_due_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_asset_maintenance_schedules_user_due ON asset_maintenance_schedules (user_id, next_due_date);
CREATE INDEX idx_asset_maintenance_schedules_asset ON asset_maintenance_schedules (asset_id);

CREATE TABLE asset_goals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target_title TEXT NOT NULL, trade_in_asset_id UUID REFERENCES assets(id) ON DELETE SET NULL,
  target_median_price NUMERIC(18,4), safe_to_buy_verdict TEXT, guardrail_report JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_asset_goals_user_title ON asset_goals (user_id, target_title);

CREATE TABLE transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  account_id UUID NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  direction TEXT NOT NULL CHECK (direction IN ('debit', 'credit', 'transfer')),
  amount NUMERIC(18,4) NOT NULL, currency CHAR(3) NOT NULL, egp_equivalent NUMERIC(18,4),
  intent_bucket TEXT, merchant TEXT, counterparty TEXT, raw_source TEXT,
  triage_status TEXT NOT NULL DEFAULT 'auto' CHECK (triage_status IN ('auto', 'pending_review', 'confirmed')),
  impulse_flag BOOLEAN NOT NULL DEFAULT FALSE, asset_id UUID REFERENCES assets(id) ON DELETE SET NULL, asset_expense_type TEXT,
  transfer_pair_id UUID REFERENCES transactions(id) ON DELETE SET NULL, idempotency_key TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, idempotency_key)
);
CREATE INDEX idx_transactions_user_account ON transactions (user_id, account_id);
CREATE INDEX idx_transactions_user_category ON transactions (user_id, primary_category_id);
CREATE INDEX idx_transactions_user_created ON transactions (user_id, created_at);
CREATE INDEX idx_transactions_user_triage ON transactions (user_id, triage_status);

CREATE TABLE budgets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  intent_bucket TEXT, monthly_limit NUMERIC(18,4) NOT NULL, currency CHAR(3) NOT NULL DEFAULT 'EGP',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_budgets_user_bucket ON budgets (user_id, intent_bucket);
CREATE INDEX idx_budgets_user_category ON budgets (user_id, primary_category_id);

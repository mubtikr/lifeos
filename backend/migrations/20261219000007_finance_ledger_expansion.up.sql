-- TASK-502 Phase 5 finance backlog: ledger notes/source/balance delta,
-- keyset index, budget bucket uniqueness, shortcut event dedup and the
-- Arabic-aware search normaliser.

ALTER TABLE transactions ADD COLUMN note TEXT;
ALTER TABLE transactions ADD COLUMN source TEXT NOT NULL DEFAULT 'capture';
ALTER TABLE transactions ADD COLUMN balance_amount NUMERIC(18,4);
UPDATE transactions
SET balance_amount = COALESCE(egp_equivalent, amount)
WHERE balance_amount IS NULL;
ALTER TABLE transactions ALTER COLUMN balance_amount SET NOT NULL;

CREATE INDEX idx_transactions_user_created_id
  ON transactions (user_id, created_at DESC, id DESC);
CREATE INDEX idx_transactions_user_bucket
  ON transactions (user_id, intent_bucket);

CREATE UNIQUE INDEX idx_budgets_user_bucket_unique
  ON budgets (user_id, intent_bucket)
  WHERE intent_bucket IS NOT NULL;

CREATE TABLE finance_shortcut_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  event_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  action TEXT NOT NULL,
  transaction_id UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, event_id)
);
CREATE INDEX idx_finance_shortcut_events_user
  ON finance_shortcut_events (user_id, created_at DESC);

-- Mirrors `lifeos_domain::finance::text::normalize_for_search`: strips
-- harakat/tatweel, unifies alef/yeh/teh-marbuta/keheh, lowercases and
-- converts Arabic-Indic digits to ASCII so `q` matches Arabic and English
-- ledger text on any client keyboard.
CREATE FUNCTION finance_normalize_text(input TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT lower(
    translate(
      replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(
        regexp_replace(input, U&'[\064B-\065F\0670\0640]', '', 'g'),
        'أ', 'ا'), 'إ', 'ا'), 'آ', 'ا'), 'ٱ', 'ا'),
        'ى', 'ي'), 'ئ', 'ي'), 'ؤ', 'و'), 'ة', 'ه'), 'ک', 'ك'), 'ی', 'ي'),
      '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'
    )
  )
$$;

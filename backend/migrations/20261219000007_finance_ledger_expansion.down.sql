DROP FUNCTION IF EXISTS finance_normalize_text(TEXT);
DROP TABLE IF EXISTS finance_shortcut_events;
DROP INDEX IF EXISTS idx_budgets_user_bucket_unique;
DROP INDEX IF EXISTS idx_transactions_user_bucket;
DROP INDEX IF EXISTS idx_transactions_user_created_id;
ALTER TABLE transactions DROP COLUMN IF EXISTS balance_amount;
ALTER TABLE transactions DROP COLUMN IF EXISTS source;
ALTER TABLE transactions DROP COLUMN IF EXISTS note;

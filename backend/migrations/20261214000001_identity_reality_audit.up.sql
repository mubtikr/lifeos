-- TASK-101: Stage 2 reality audit persistence.
--
-- Expand-only column: the Over-Constraint rule must stay enforceable on later
-- floor updates, and Doc 07 §2's frozen baseline defines no home for the
-- audited commitments. Nullable, so existing rows are untouched (no backfill).
ALTER TABLE identity_profiles ADD COLUMN reality_audit JSONB;

-- One profile row per user: the upsert relies on this unique index, and
-- concurrent first-writes can no longer insert duplicates.
CREATE UNIQUE INDEX IF NOT EXISTS idx_identity_profiles_user_unique
  ON identity_profiles (user_id);

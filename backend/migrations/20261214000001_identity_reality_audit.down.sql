DROP INDEX IF EXISTS idx_identity_profiles_user_unique;
ALTER TABLE identity_profiles DROP COLUMN IF EXISTS reality_audit;

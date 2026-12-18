-- Leading (user_id, ...) index for sensory_preferences (TASK-505A schema
-- contract checked by db::schema_tests; the table is keyed by user_id so the
-- primary key alone does not satisfy the per-tenant index manifest).

CREATE INDEX IF NOT EXISTS idx_sensory_preferences_user_updated
  ON sensory_preferences (user_id, updated_at DESC);

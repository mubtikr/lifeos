DROP INDEX IF EXISTS idx_memory_facts_tsv_arabic;
DROP FUNCTION IF EXISTS lifeos_normalize_arabic(TEXT);
DROP INDEX IF EXISTS idx_memory_facts_user_deleted;
DROP INDEX IF EXISTS idx_memory_facts_user_live_created;
ALTER TABLE memory_facts
  DROP COLUMN IF EXISTS source_excerpt,
  DROP COLUMN IF EXISTS source_title,
  DROP COLUMN IF EXISTS deleted_at;

-- T-API-02: Memory Inspector support — soft delete, provenance enrichment
-- columns and Arabic-normalized lexical search.

ALTER TABLE memory_facts
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS source_title TEXT,
  ADD COLUMN IF NOT EXISTS source_excerpt TEXT;

CREATE INDEX IF NOT EXISTS idx_memory_facts_user_live_created
  ON memory_facts (user_id, created_at DESC, id)
  WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_memory_facts_user_deleted
  ON memory_facts (user_id, deleted_at)
  WHERE deleted_at IS NOT NULL;

-- Deterministic Arabic normalization used by lexical memory search:
-- unifies alef variants (أ إ آ ٱ -> ا), alef maqsura (ى -> ي), ta marbuta
-- (ة -> ه), strips diacritics/tatweel/superscript alef, folds case and
-- converts Arabic-Indic digits to ASCII digits.
CREATE OR REPLACE FUNCTION lifeos_normalize_arabic(input TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT translate(
    lower(input),
    U&'\0623\0625\0622\0671\0649\0629\064B\064C\064D\064E\064F\0650\0651\0652\0640\0670\0660\0661\0662\0663\0664\0665\0666\0667\0668\0669\06F0\06F1\06F2\06F3\06F4\06F5\06F6\06F7\06F8\06F9',
    U&'\0627\0627\0627\0627\064A\0647' || '01234567890123456789'
  )
$$;

CREATE INDEX IF NOT EXISTS idx_memory_facts_tsv_arabic
  ON memory_facts USING gin (to_tsvector('simple', lifeos_normalize_arabic(fact_text)));

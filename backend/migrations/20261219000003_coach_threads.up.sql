-- T-P2-01: Future Self coach threads + persisted messages/cards.
-- Expand-only migration: two brand-new tables, no existing column changes and
-- no backfill required.

CREATE TABLE IF NOT EXISTS coach_threads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT,
  context_pillar TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_message_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_coach_threads_user_updated
  ON coach_threads (user_id, updated_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS coach_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  thread_id UUID NOT NULL REFERENCES coach_threads(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  cards JSONB NOT NULL DEFAULT '[]'::jsonb,
  client_message_id TEXT,
  tokens_in INTEGER NOT NULL DEFAULT 0,
  tokens_out INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_coach_messages_user_thread_created
  ON coach_messages (user_id, thread_id, created_at ASC, id ASC);
CREATE INDEX IF NOT EXISTS idx_coach_messages_user_client_message
  ON coach_messages (user_id, client_message_id);
CREATE UNIQUE INDEX IF NOT EXISTS uq_coach_messages_user_client_user_message
  ON coach_messages (user_id, client_message_id)
  WHERE client_message_id IS NOT NULL AND role = 'user';

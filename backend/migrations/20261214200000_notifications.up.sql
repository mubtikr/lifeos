-- TASK-202: durable notification log (Tier 0 silent log) and anti-nagging state.
-- Doc 04 §8 (4-Tier Interruption Protocol), Doc 06 §2.4 (multi-tenant law).

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  idempotency_key TEXT NOT NULL,
  event_name TEXT NOT NULL,
  tier SMALLINT NOT NULL CHECK (tier BETWEEN 0 AND 3),
  category TEXT NOT NULL CHECK (category IN (
    'prayer', 'transactional', 'drift', 'health', 'finance',
    'relationship', 'work', 'habit', 'digest', 'system'
  )),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  status TEXT NOT NULL CHECK (status IN (
    'silent_log', 'queued', 'dispatching', 'delivered', 'demoted_digest',
    'digest_batched', 'suppressed_cooldown', 'deferred_quiet', 'failed'
  )),
  deliver_at TIMESTAMPTZ,
  delivered_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, idempotency_key)
);

CREATE INDEX idx_notifications_user_status_deliver
  ON notifications (user_id, status, deliver_at);
CREATE INDEX idx_notifications_user_tier_category_created
  ON notifications (user_id, tier, category, created_at);

CREATE TABLE notification_nudge_state (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  nudge_type TEXT NOT NULL,
  consecutive_dismissals SMALLINT NOT NULL DEFAULT 0,
  cooldown_stage SMALLINT NOT NULL DEFAULT 0,
  cooldown_until TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, nudge_type)
);

CREATE INDEX idx_notification_nudge_state_user
  ON notification_nudge_state (user_id, nudge_type);

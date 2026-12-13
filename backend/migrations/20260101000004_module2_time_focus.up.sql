CREATE TABLE daily_highlights (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  date DATE NOT NULL, title TEXT NOT NULL, category TEXT NOT NULL CHECK (category IN ('urgency', 'satisfaction', 'joy')),
  scheduled_start TIMESTAMPTZ, scheduled_end TIMESTAMPTZ, status TEXT NOT NULL, blocker_tag TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_daily_highlights_user_date ON daily_highlights (user_id, date);
CREATE INDEX idx_daily_highlights_user_start ON daily_highlights (user_id, scheduled_start);

CREATE TABLE memory_anchors (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  date DATE NOT NULL, sentence TEXT NOT NULL, photo_r2_key TEXT, energy_rating SMALLINT, focus_rating SMALLINT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_memory_anchors_user_date ON memory_anchors (user_id, date);

CREATE TABLE laser_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  highlight_id UUID REFERENCES daily_highlights(id) ON DELETE SET NULL,
  started_at TIMESTAMPTZ NOT NULL, ended_at TIMESTAMPTZ,
  mode TEXT NOT NULL CHECK (mode IN ('standard', 'deep_lock', 'research')), bypass_logs JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_laser_sessions_user_started ON laser_sessions (user_id, started_at);
CREATE INDEX idx_laser_sessions_highlight ON laser_sessions (highlight_id);

-- TimescaleDB hypertable: the partition column must be part of every unique constraint.
CREATE TABLE activity_sessions (
  id UUID NOT NULL DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  started_at TIMESTAMPTZ NOT NULL, duration_sec INTEGER NOT NULL,
  device_id UUID REFERENCES devices(id) ON DELETE SET NULL,
  app_bundle_id TEXT, sanitized_domain TEXT, focus_class TEXT, client_event_id TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, client_event_id, started_at), PRIMARY KEY (id, started_at)
);
SELECT create_hypertable('activity_sessions', 'started_at', migrate_data => TRUE);
CREATE INDEX idx_activity_sessions_user_started ON activity_sessions (user_id, started_at);
CREATE INDEX idx_activity_sessions_user_domain ON activity_sessions (user_id, sanitized_domain);

CREATE TABLE calendar_proposals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  source_module TEXT NOT NULL, title TEXT NOT NULL, cognitive_profile TEXT,
  proposed_start TIMESTAMPTZ NOT NULL, proposed_end TIMESTAMPTZ NOT NULL, rationale TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'shifted', 'dismissed')),
  external_event_id TEXT, lifeos_event_id UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_calendar_proposals_user_status ON calendar_proposals (user_id, status);
CREATE INDEX idx_calendar_proposals_user_start ON calendar_proposals (user_id, proposed_start);

CREATE TABLE calendar_auto_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  rule_type TEXT NOT NULL, enabled BOOLEAN NOT NULL DEFAULT TRUE, buffer_minutes SMALLINT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_calendar_auto_rules_user_rule ON calendar_auto_rules (user_id, rule_type);

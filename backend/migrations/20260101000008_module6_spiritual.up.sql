CREATE TABLE prayer_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  date DATE NOT NULL, prayer_name TEXT NOT NULL CHECK (prayer_name IN ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha')),
  status TEXT NOT NULL CHECK (status IN ('congregation', 'ontime', 'late', 'missed')), client_event_id TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE (user_id, client_event_id)
);
CREATE INDEX idx_prayer_logs_user_date ON prayer_logs (user_id, date);

CREATE TABLE relationships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  ring TEXT NOT NULL CHECK (ring IN ('household', 'close_kin', 'extended_kin', 'mentors', 'professional_network')),
  cadence_days INTEGER, last_contact_at TIMESTAMPTZ, notes_encrypted BYTEA, communication_style TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_relationships_user_ring ON relationships (user_id, ring);
CREATE INDEX idx_relationships_user_last_contact ON relationships (user_id, last_contact_at);

CREATE TABLE relationship_interactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  relationship_id UUID NOT NULL REFERENCES relationships(id) ON DELETE CASCADE,
  interaction_type TEXT NOT NULL, occurred_at TIMESTAMPTZ NOT NULL, summary TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_relationship_interactions_user_occurred ON relationship_interactions (user_id, occurred_at);
CREATE INDEX idx_relationship_interactions_relationship ON relationship_interactions (relationship_id);

CREATE TABLE commitments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  relationship_id UUID REFERENCES relationships(id) ON DELETE SET NULL,
  direction TEXT NOT NULL CHECK (direction IN ('owed_by_me', 'waiting_for')),
  description TEXT NOT NULL, due_date DATE, status TEXT NOT NULL, source_session_id UUID, linked_task_id UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_commitments_user_direction ON commitments (user_id, direction);
CREATE INDEX idx_commitments_relationship ON commitments (relationship_id);

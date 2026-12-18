-- Ambient Sensory Bus preferences, idempotent ingest audit and triage
-- proposals (TASK-505A; Doc 03 §5, Doc 07 §3.1). Additive only.

CREATE TABLE IF NOT EXISTS sensory_preferences (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  listening_paused BOOLEAN NOT NULL DEFAULT FALSE,
  retention_mode TEXT NOT NULL DEFAULT 'zero_raw_audio',
  policy JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS sensory_ingest_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  device_id UUID NOT NULL REFERENCES sensory_devices(id) ON DELETE CASCADE,
  sequence_id TEXT NOT NULL,
  utterances JSONB NOT NULL DEFAULT '[]'::jsonb,
  status TEXT NOT NULL CHECK (status IN ('buffered', 'distilled', 'dropped_in_ram', 'forgotten')),
  classification_summary JSONB NOT NULL DEFAULT '{}'::jsonb,
  raw_audio_bytes INTEGER NOT NULL DEFAULT 0,
  raw_audio_purged_at TIMESTAMPTZ,
  session_id UUID REFERENCES ambient_sessions(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, device_id, sequence_id)
);
CREATE INDEX IF NOT EXISTS idx_sensory_ingest_user_created
  ON sensory_ingest_events (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sensory_ingest_user_status
  ON sensory_ingest_events (user_id, status);

CREATE TABLE IF NOT EXISTS sensory_proposals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  commitment_id UUID REFERENCES commitments(id) ON DELETE SET NULL,
  calendar_proposal_id UUID REFERENCES calendar_proposals(id) ON DELETE SET NULL,
  kind TEXT NOT NULL CHECK (kind IN ('commitment_by_me', 'commitment_to_me')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'dismissed')),
  person_name TEXT,
  title TEXT NOT NULL,
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  external_task_id TEXT,
  approved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_sensory_proposals_user_status
  ON sensory_proposals (user_id, status, created_at DESC);

ALTER TABLE speaker_profiles
  ADD COLUMN IF NOT EXISTS opt_in_consent_at TIMESTAMPTZ;

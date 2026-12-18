-- T-API-04 Deen / Focus / Rituals backend expansion: prayer settings and
-- deterministic prayer upsert, persisted zakat profile, interaction
-- idempotency, bypass/drift persistence and drift settings.

CREATE TABLE IF NOT EXISTS prayer_settings (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    city TEXT,
    country TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    timezone TEXT NOT NULL DEFAULT 'Africa/Cairo',
    method TEXT NOT NULL DEFAULT 'egyptian',
    location_consent BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_prayer_settings_user_updated
    ON prayer_settings (user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS zakat_profiles (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    anchor_date DATE NOT NULL,
    nisab_egp NUMERIC(18,4) NOT NULL CHECK (nisab_egp > 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_zakat_profiles_user_anchor
    ON zakat_profiles (user_id, anchor_date);

ALTER TABLE relationship_interactions
    ADD COLUMN IF NOT EXISTS client_event_id TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS uq_relationship_interactions_client_event
    ON relationship_interactions (user_id, client_event_id)
    WHERE client_event_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS laser_bypass_events (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    session_id UUID REFERENCES laser_sessions(id) ON DELETE SET NULL,
    client_event_id TEXT NOT NULL,
    channel TEXT NOT NULL,
    domain TEXT,
    statement TEXT,
    emergency_reason TEXT,
    occurred_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, client_event_id)
);

CREATE INDEX IF NOT EXISTS idx_laser_bypass_events_user_occurred
    ON laser_bypass_events (user_id, occurred_at DESC);

CREATE TABLE IF NOT EXISTS laser_drift_events (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    client_event_id TEXT NOT NULL,
    event_type TEXT NOT NULL CHECK (event_type IN ('ack', 'dismiss', 'closed_tab', 'returned')),
    domain TEXT,
    drift_minutes DOUBLE PRECISION,
    occurred_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, client_event_id)
);

CREATE INDEX IF NOT EXISTS idx_laser_drift_events_user_occurred
    ON laser_drift_events (user_id, occurred_at DESC);

CREATE TABLE IF NOT EXISTS laser_drift_settings (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    sensitivity TEXT NOT NULL DEFAULT 'medium' CHECK (sensitivity IN ('low', 'medium', 'high')),
    grace_minutes INTEGER NOT NULL DEFAULT 5 CHECK (grace_minutes >= 0 AND grace_minutes <= 120),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_laser_drift_settings_user_updated
    ON laser_drift_settings (user_id, updated_at DESC);

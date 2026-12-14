-- TASK-010: pairing-as-sign-in identity: device display name (shown on the
-- phone's confirm sheet) and remote revocation timestamp. Expand-only.
ALTER TABLE devices ADD COLUMN device_name TEXT;
ALTER TABLE devices ADD COLUMN revoked_at TIMESTAMPTZ;

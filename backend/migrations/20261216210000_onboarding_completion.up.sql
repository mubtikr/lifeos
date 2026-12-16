-- TASK-013: server source of truth for onboarding completion so a reinstall
-- or a new device never replays the excavation wizard.
--
-- Expand-only: one nullable stamp on the account row. Accounts that finished
-- the three-stage wizard before this migration derive as complete: a profile
-- carrying its Stage 2 reality audit plus at least one pillar floor plus at
-- least one season goal is exactly what the wizard persists (TASK-101). The
-- stamp uses the latest write among the three artefacts.
ALTER TABLE users ADD COLUMN IF NOT EXISTS onboarding_completed_at TIMESTAMPTZ;

UPDATE users u
SET onboarding_completed_at = GREATEST(
    (SELECT MAX(p.updated_at) FROM identity_profiles p WHERE p.user_id = u.id),
    (SELECT MAX(lp.updated_at) FROM life_pillars lp WHERE lp.user_id = u.id),
    (SELECT MAX(g.updated_at) FROM goals g WHERE g.user_id = u.id)
)
WHERE u.onboarding_completed_at IS NULL
  AND EXISTS (
      SELECT 1 FROM identity_profiles p
      WHERE p.user_id = u.id AND p.reality_audit IS NOT NULL
  )
  AND EXISTS (SELECT 1 FROM life_pillars lp WHERE lp.user_id = u.id)
  AND EXISTS (SELECT 1 FROM goals g WHERE g.user_id = u.id);

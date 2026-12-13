-- TimescaleDB hypertable: the partition column must be part of every unique constraint.
CREATE TABLE biometric_samples (
  id UUID NOT NULL DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  recorded_at TIMESTAMPTZ NOT NULL, metric_type TEXT NOT NULL,
  value DOUBLE PRECISION NOT NULL, unit TEXT, source TEXT, client_event_id TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, client_event_id, recorded_at), PRIMARY KEY (id, recorded_at)
);
SELECT create_hypertable('biometric_samples', 'recorded_at', migrate_data => TRUE);
CREATE INDEX idx_biometric_samples_user_recorded ON biometric_samples (user_id, recorded_at);
CREATE INDEX idx_biometric_samples_user_metric ON biometric_samples (user_id, metric_type);

CREATE TABLE daily_readiness (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  date DATE NOT NULL, score SMALLINT, is_calibrating BOOLEAN NOT NULL DEFAULT FALSE, subjective_score SMALLINT, breakdown JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_daily_readiness_user_date ON daily_readiness (user_id, date);

CREATE TABLE health_conditions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  condition_name TEXT NOT NULL, category TEXT, severity TEXT, safety_constraints JSONB, active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_health_conditions_user_active ON health_conditions (user_id, active);

CREATE TABLE habits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  pillar_id UUID NOT NULL REFERENCES life_pillars(id) ON DELETE CASCADE,
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL,
  title TEXT NOT NULL, anchor_event TEXT, seed_action TEXT, target_action TEXT,
  stage TEXT NOT NULL DEFAULT 'incubator' CHECK (stage IN ('incubator', 'seed', 'sprout', 'rooted', 'maintenance')),
  momentum_score NUMERIC(5,2) NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_habits_user_pillar ON habits (user_id, pillar_id);
CREATE INDEX idx_habits_user_stage ON habits (user_id, stage);
CREATE INDEX idx_habits_user_category ON habits (user_id, primary_category_id);

CREATE TABLE habit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  habit_id UUID NOT NULL REFERENCES habits(id) ON DELETE CASCADE, date DATE NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('done', 'skipped', 'grace')), client_event_id TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE (user_id, client_event_id)
);
CREATE INDEX idx_habit_logs_user_date ON habit_logs (user_id, date);
CREATE INDEX idx_habit_logs_habit_date ON habit_logs (habit_id, date);

CREATE TABLE health_regimens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  regimen_type TEXT NOT NULL CHECK (regimen_type IN ('prescription_critical', 'daily_supplement', 'temporary_course', 'as_needed_prn')),
  active_ingredients TEXT[] NOT NULL DEFAULT '{}', dosage_amount NUMERIC(10,3), dosage_unit TEXT, timing_anchor TEXT,
  food_rule TEXT CHECK (food_rule IN ('empty_stomach', 'with_meal', 'with_fatty_meal', 'any')),
  fasted_buffer_min SMALLINT, brand_consistency_required BOOLEAN NOT NULL DEFAULT FALSE,
  pills_remaining SMALLINT, pack_size SMALLINT, refill_threshold_days SMALLINT, estimated_pack_cost_egp NUMERIC(18,4),
  primary_category_id UUID REFERENCES life_categories(id) ON DELETE SET NULL, active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_health_regimens_user_active ON health_regimens (user_id, active);
CREATE INDEX idx_health_regimens_user_category ON health_regimens (user_id, primary_category_id);

CREATE TABLE regimen_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  regimen_id UUID NOT NULL REFERENCES health_regimens(id) ON DELETE CASCADE,
  scheduled_for TIMESTAMPTZ NOT NULL, taken_at TIMESTAMPTZ,
  status TEXT NOT NULL CHECK (status IN ('taken', 'skipped', 'late', 'missed')),
  shifted_by_conflict BOOLEAN NOT NULL DEFAULT FALSE, notes TEXT, client_event_id TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), UNIQUE (user_id, client_event_id)
);
CREATE INDEX idx_regimen_logs_user_scheduled ON regimen_logs (user_id, scheduled_for);
CREATE INDEX idx_regimen_logs_regimen ON regimen_logs (regimen_id);

CREATE TABLE health_lab_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  panel_name TEXT, biomarker_key TEXT NOT NULL, value NUMERIC(12,4), unit TEXT,
  ref_low NUMERIC(12,4), ref_high NUMERIC(12,4), tested_at TIMESTAMPTZ, next_due_date DATE, notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_health_lab_results_user_biomarker ON health_lab_results (user_id, biomarker_key);
CREATE INDEX idx_health_lab_results_user_tested ON health_lab_results (user_id, tested_at);

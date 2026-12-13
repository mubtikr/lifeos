-- TASK-203A: recurring income / bill scheduler with the 72h pre-charge window.
CREATE TABLE finance_recurring_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  direction TEXT NOT NULL CHECK (direction IN ('income', 'bill')),
  title TEXT NOT NULL,
  amount NUMERIC(18,4) NOT NULL,
  currency CHAR(3) NOT NULL,
  account_id UUID REFERENCES accounts(id) ON DELETE SET NULL,
  cadence TEXT NOT NULL CHECK (cadence IN ('weekly', 'monthly', 'custom')),
  anchor_date DATE NOT NULL,
  next_due_date DATE NOT NULL,
  alert_lead_hours SMALLINT NOT NULL DEFAULT 72,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_finance_recurring_user_due ON finance_recurring_schedules (user_id, next_due_date);
CREATE INDEX idx_finance_recurring_user_active ON finance_recurring_schedules (user_id, active);

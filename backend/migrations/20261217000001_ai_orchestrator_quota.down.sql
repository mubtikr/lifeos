-- TASK-404 rollback: drops the System 2 quota ledger and weekly review store.
DROP TABLE IF EXISTS ai_weekly_reviews;
DROP TABLE IF EXISTS ai_quota_usage;

//! Live card enricher (T-P2-01): binds stable action IDs and live statuses
//! onto System 2 cards using `calendar_proposals`, `mcp_tool_approvals`,
//! `ai_weekly_reviews`, `memory_anchors` and `acquisition_recommendations`.

use std::collections::HashMap;

use async_trait::async_trait;
use chrono::{DateTime, Duration, NaiveDate, Utc};
use lifeos_application::ai_orchestrator::briefing::week_start_for;
use lifeos_application::ai_orchestrator::coach::CoachCardEnricher;
use lifeos_domain::ai_orchestrator::cards::{AcquisitionRoiStructured, CoachCard, MemoryDay};
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

#[derive(Debug, FromRow)]
struct ProposalRow {
    id: Uuid,
    proposed_start: DateTime<Utc>,
    proposed_end: DateTime<Utc>,
    rationale: Option<String>,
    status: String,
}

#[derive(Debug, FromRow)]
struct ApprovalRow {
    id: Uuid,
    server_name: String,
    tool_name: String,
    arguments_json: serde_json::Value,
    status: String,
    expires_at: DateTime<Utc>,
    read_only: bool,
}

#[derive(Debug, FromRow)]
struct AnchorRow {
    id: Uuid,
    date: NaiveDate,
    sentence: String,
    photo_r2_key: Option<String>,
}

#[derive(Debug, FromRow)]
struct AcquisitionRow {
    id: Uuid,
    tier_resolved: Option<String>,
    budget_ok: Option<bool>,
    free_option: Option<serde_json::Value>,
    paid_option: Option<serde_json::Value>,
}

/// PostgreSQL-backed coach card enricher.
pub struct PgCoachCardEnricher {
    pool: PgPool,
}

impl PgCoachCardEnricher {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    async fn find_proposal(
        &self,
        user_id: Uuid,
        proposal_id: Option<Uuid>,
        title: &str,
        summary: &str,
    ) -> Result<Option<ProposalRow>, AiOrchestratorError> {
        if let Some(id) = proposal_id {
            let row = sqlx::query_as::<_, ProposalRow>(
                "SELECT id, proposed_start, proposed_end, rationale, status \
                 FROM calendar_proposals WHERE user_id = $1 AND id = $2",
            )
            .bind(user_id)
            .bind(id)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
            if row.is_some() {
                return Ok(row);
            }
        }
        let candidates = [title.trim(), summary.trim()];
        for candidate in candidates {
            if candidate.is_empty() {
                continue;
            }
            let row = sqlx::query_as::<_, ProposalRow>(
                "SELECT id, proposed_start, proposed_end, rationale, status \
                 FROM calendar_proposals \
                 WHERE user_id = $1 AND title = $2 \
                 ORDER BY (status = 'pending') DESC, proposed_start DESC LIMIT 1",
            )
            .bind(user_id)
            .bind(candidate)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
            if row.is_some() {
                return Ok(row);
            }
        }
        let row = sqlx::query_as::<_, ProposalRow>(
            "SELECT id, proposed_start, proposed_end, rationale, status \
             FROM calendar_proposals \
             WHERE user_id = $1 AND status = 'pending' \
             ORDER BY proposed_start ASC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row)
    }

    async fn find_approval(
        &self,
        user_id: Uuid,
        approval_id: Option<Uuid>,
        server: &str,
        tool: &str,
    ) -> Result<Option<ApprovalRow>, AiOrchestratorError> {
        if let Some(id) = approval_id {
            let row = sqlx::query_as::<_, ApprovalRow>(
                "SELECT a.id, s.name AS server_name, a.tool_name, a.arguments_json, \
                        a.status, a.expires_at, \
                        COALESCE((SELECT tc.read_only_hint FROM mcp_tools_cache tc \
                          WHERE tc.user_id = a.user_id AND tc.server_id = a.server_id \
                            AND tc.tool_name = a.tool_name \
                          ORDER BY tc.created_at DESC LIMIT 1), FALSE) AS read_only \
                 FROM mcp_tool_approvals a \
                 JOIN mcp_servers s ON s.id = a.server_id AND s.user_id = a.user_id \
                 WHERE a.user_id = $1 AND a.id = $2",
            )
            .bind(user_id)
            .bind(id)
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
            if row.is_some() {
                return Ok(row);
            }
        }
        if !server.trim().is_empty() && !tool.trim().is_empty() {
            let row = sqlx::query_as::<_, ApprovalRow>(
                "SELECT a.id, s.name AS server_name, a.tool_name, a.arguments_json, \
                        a.status, a.expires_at, \
                        COALESCE((SELECT tc.read_only_hint FROM mcp_tools_cache tc \
                          WHERE tc.user_id = a.user_id AND tc.server_id = a.server_id \
                            AND tc.tool_name = a.tool_name \
                          ORDER BY tc.created_at DESC LIMIT 1), FALSE) AS read_only \
                 FROM mcp_tool_approvals a \
                 JOIN mcp_servers s ON s.id = a.server_id AND s.user_id = a.user_id \
                 WHERE a.user_id = $1 AND s.name = $2 AND a.tool_name = $3 \
                 ORDER BY (a.status = 'pending') DESC, a.created_at DESC LIMIT 1",
            )
            .bind(user_id)
            .bind(server.trim())
            .bind(tool.trim())
            .fetch_optional(&self.pool)
            .await
            .map_err(store_error)?;
            if row.is_some() {
                return Ok(row);
            }
        }
        let row = sqlx::query_as::<_, ApprovalRow>(
            "SELECT a.id, s.name AS server_name, a.tool_name, a.arguments_json, \
                    a.status, a.expires_at, \
                    COALESCE((SELECT tc.read_only_hint FROM mcp_tools_cache tc \
                      WHERE tc.user_id = a.user_id AND tc.server_id = a.server_id \
                        AND tc.tool_name = a.tool_name \
                      ORDER BY tc.created_at DESC LIMIT 1), FALSE) AS read_only \
             FROM mcp_tool_approvals a \
             JOIN mcp_servers s ON s.id = a.server_id AND s.user_id = a.user_id \
             WHERE a.user_id = $1 AND a.status = 'pending' \
             ORDER BY a.created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row)
    }

    async fn load_week_anchors(
        &self,
        user_id: Uuid,
        week_start: NaiveDate,
    ) -> Result<Vec<AnchorRow>, AiOrchestratorError> {
        let week_end = week_start + Duration::days(7);
        let mut anchors = sqlx::query_as::<_, AnchorRow>(
            "SELECT id, date, sentence, photo_r2_key FROM memory_anchors \
             WHERE user_id = $1 AND date >= $2 AND date < $3 \
             ORDER BY date ASC, created_at ASC LIMIT 7",
        )
        .bind(user_id)
        .bind(week_start)
        .bind(week_end)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        if anchors.is_empty() {
            let mut latest = sqlx::query_as::<_, AnchorRow>(
                "SELECT id, date, sentence, photo_r2_key FROM memory_anchors \
                 WHERE user_id = $1 ORDER BY date DESC, created_at DESC LIMIT 7",
            )
            .bind(user_id)
            .fetch_all(&self.pool)
            .await
            .map_err(store_error)?;
            latest.reverse();
            anchors = latest;
        }
        Ok(anchors)
    }

    async fn enrich_scorecard(
        &self,
        user_id: Uuid,
        week_start: &mut Option<NaiveDate>,
        memory_days: &mut Vec<MemoryDay>,
        memory_strip_days: &mut u32,
        review_id: &mut Option<Uuid>,
    ) -> Result<(), AiOrchestratorError> {
        let (resolved_week, resolved_review) = match *week_start {
            Some(week) => {
                let id: Option<Uuid> = sqlx::query_scalar(
                    "SELECT id FROM ai_weekly_reviews \
                     WHERE user_id = $1 AND week_start = $2",
                )
                .bind(user_id)
                .bind(week)
                .fetch_optional(&self.pool)
                .await
                .map_err(store_error)?;
                (week, id)
            }
            None => {
                let row: Option<(NaiveDate, Uuid)> = sqlx::query_as(
                    "SELECT week_start, id FROM ai_weekly_reviews \
                     WHERE user_id = $1 ORDER BY week_start DESC LIMIT 1",
                )
                .bind(user_id)
                .fetch_optional(&self.pool)
                .await
                .map_err(store_error)?;
                match row {
                    Some((week, id)) => (week, Some(id)),
                    None => (week_start_for(Utc::now()), None),
                }
            }
        };
        *week_start = Some(resolved_week);
        if review_id.is_none() {
            *review_id = resolved_review;
        }
        let anchors = self.load_week_anchors(user_id, resolved_week).await?;
        let by_date: HashMap<NaiveDate, &AnchorRow> =
            anchors.iter().map(|anchor| (anchor.date, anchor)).collect();
        if memory_days.is_empty() {
            *memory_days = anchors
                .iter()
                .map(|anchor| MemoryDay {
                    date: Some(anchor.date),
                    sentence: Some(anchor.sentence.clone()),
                    thumbnail_url: None,
                    thumbnail_r2_key: anchor.photo_r2_key.clone(),
                    thumbnail: anchor.photo_r2_key.clone(),
                    review_id: Some(anchor.id),
                })
                .collect();
        } else {
            for day in memory_days.iter_mut() {
                if let Some(date) = day.date {
                    if let Some(anchor) = by_date.get(&date) {
                        if day.sentence.is_none() {
                            day.sentence = Some(anchor.sentence.clone());
                        }
                        if day.thumbnail_r2_key.is_none() {
                            day.thumbnail_r2_key = anchor.photo_r2_key.clone();
                        }
                        if day.thumbnail.is_none() {
                            day.thumbnail = anchor.photo_r2_key.clone();
                        }
                        if day.review_id.is_none() {
                            day.review_id = Some(anchor.id);
                        }
                    }
                }
            }
        }
        if *memory_strip_days == 0 && !memory_days.is_empty() {
            *memory_strip_days = u32::try_from(memory_days.len()).unwrap_or(u32::MAX);
        }
        Ok(())
    }

    async fn latest_acquisition(
        &self,
        user_id: Uuid,
    ) -> Result<Option<AcquisitionRow>, AiOrchestratorError> {
        sqlx::query_as::<_, AcquisitionRow>(
            "SELECT id, tier_resolved, budget_ok, free_option, paid_option \
             FROM acquisition_recommendations WHERE user_id = $1 \
             ORDER BY created_at DESC LIMIT 1",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)
    }
}

fn store_error(error: impl std::fmt::Display) -> AiOrchestratorError {
    AiOrchestratorError::Store(error.to_string())
}

fn option_url(value: &Option<serde_json::Value>) -> Option<String> {
    value
        .as_ref()
        .and_then(|json| json.get("url").or_else(|| json.get("link")))
        .and_then(serde_json::Value::as_str)
        .map(str::to_owned)
}

fn option_price(value: &Option<serde_json::Value>) -> Option<String> {
    let json = value.as_ref()?;
    let field = json.get("price").or_else(|| json.get("cost"))?;
    if let Some(text) = field.as_str() {
        Some(text.to_owned())
    } else if field.is_null() {
        None
    } else {
        Some(field.to_string())
    }
}

#[async_trait]
impl CoachCardEnricher for PgCoachCardEnricher {
    async fn enrich_cards(
        &self,
        user_id: Uuid,
        cards: &mut [CoachCard],
    ) -> Result<(), AiOrchestratorError> {
        for card in cards {
            match card {
                CoachCard::SupervisorProposal {
                    title,
                    summary,
                    proposal_id,
                    start,
                    end,
                    rationale,
                    status,
                } => {
                    if let Some(row) = self
                        .find_proposal(user_id, *proposal_id, title, summary)
                        .await?
                    {
                        *proposal_id = Some(row.id);
                        *start = Some(row.proposed_start);
                        *end = Some(row.proposed_end);
                        *rationale = row.rationale;
                        *status = Some(row.status);
                    }
                }
                CoachCard::McpApproval {
                    server,
                    tool,
                    arguments,
                    read_only,
                    approval_id,
                    expires,
                    status,
                } => {
                    if let Some(row) = self
                        .find_approval(user_id, *approval_id, server, tool)
                        .await?
                    {
                        *server = row.server_name;
                        *tool = row.tool_name;
                        *arguments = row.arguments_json;
                        *read_only = row.read_only;
                        *approval_id = Some(row.id);
                        *expires = Some(row.expires_at);
                        *status = Some(row.status);
                    }
                }
                CoachCard::WeeklyScorecard {
                    week_start,
                    memory_days,
                    memory_strip_days,
                    review_id,
                    ..
                } => {
                    self.enrich_scorecard(
                        user_id,
                        week_start,
                        memory_days,
                        memory_strip_days,
                        review_id,
                    )
                    .await?;
                }
                CoachCard::AcquisitionRoi { structured, .. } => {
                    if structured.is_none() {
                        if let Some(row) = self.latest_acquisition(user_id).await? {
                            *structured = Some(AcquisitionRoiStructured {
                                recommendation_id: Some(row.id),
                                tier_resolved: row.tier_resolved,
                                free_url: option_url(&row.free_option),
                                paid_url: option_url(&row.paid_option),
                                paid_price: option_price(&row.paid_option),
                                budget_ok: row.budget_ok,
                                budget_remaining: None,
                                budget_currency: None,
                                skipped_tiers: Vec::new(),
                            });
                        }
                    }
                }
            }
        }
        Ok(())
    }
}

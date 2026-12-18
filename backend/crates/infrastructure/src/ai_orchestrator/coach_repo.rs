//! PostgreSQL coach thread/message repository (T-P2-01; `coach_threads`,
//! `coach_messages`). Every statement is tenant scoped by `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::ai_orchestrator::coach::{
    CoachMessagePage, CoachMessageRecord, CoachRepository, CoachRole, CoachThread, CoachTurn,
    NewCoachMessage,
};
use lifeos_domain::ai_orchestrator::cards::CoachCard;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

#[derive(Debug, FromRow)]
struct ThreadRow {
    id: Uuid,
    user_id: Uuid,
    title: Option<String>,
    context_pillar: Option<String>,
    created_at: DateTime<Utc>,
    updated_at: DateTime<Utc>,
    last_message_at: Option<DateTime<Utc>>,
}

impl ThreadRow {
    fn into_thread(self) -> CoachThread {
        CoachThread {
            id: self.id,
            user_id: self.user_id,
            title: self.title,
            context_pillar: self.context_pillar,
            created_at: self.created_at,
            updated_at: self.updated_at,
            last_message_at: self.last_message_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct MessageRow {
    id: Uuid,
    thread_id: Uuid,
    user_id: Uuid,
    role: String,
    content: String,
    cards: serde_json::Value,
    client_message_id: Option<String>,
    tokens_in: i32,
    tokens_out: i32,
    created_at: DateTime<Utc>,
}

impl MessageRow {
    fn into_record(self) -> Result<CoachMessageRecord, AiOrchestratorError> {
        let role = CoachRole::parse(&self.role).ok_or_else(|| {
            AiOrchestratorError::Store(format!("unknown coach message role: {}", self.role))
        })?;
        let cards: Vec<CoachCard> = serde_json::from_value(self.cards).map_err(store_error)?;
        Ok(CoachMessageRecord {
            id: self.id,
            thread_id: self.thread_id,
            user_id: self.user_id,
            role,
            content: self.content,
            cards,
            client_message_id: self.client_message_id,
            tokens_in: u32::try_from(self.tokens_in).unwrap_or(0),
            tokens_out: u32::try_from(self.tokens_out).unwrap_or(0),
            created_at: self.created_at,
        })
    }
}

/// PostgreSQL-backed coach thread/message repository.
pub struct PgCoachRepository {
    pool: PgPool,
}

impl PgCoachRepository {
    /// Wraps a connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn store_error(error: impl std::fmt::Display) -> AiOrchestratorError {
    AiOrchestratorError::Store(error.to_string())
}

fn encode_cursor(offset: usize) -> String {
    format!("m1:{offset:x}")
}

fn decode_cursor(raw: &str) -> Result<usize, AiOrchestratorError> {
    let hex = raw
        .strip_prefix("m1:")
        .ok_or_else(|| AiOrchestratorError::InvalidRequest("invalid cursor".to_owned()))?;
    usize::from_str_radix(hex, 16)
        .map_err(|_| AiOrchestratorError::InvalidRequest("invalid cursor".to_owned()))
}

fn tokens_i32(tokens: u32, field: &str) -> Result<i32, AiOrchestratorError> {
    i32::try_from(tokens)
        .map_err(|_| AiOrchestratorError::InvalidRequest(format!("{field} out of range")))
}

#[async_trait]
impl CoachRepository for PgCoachRepository {
    async fn create_thread(
        &self,
        user_id: Uuid,
        title: Option<String>,
        context_pillar: Option<String>,
    ) -> Result<CoachThread, AiOrchestratorError> {
        let thread_id = Uuid::new_v4();
        let row = sqlx::query_as::<_, ThreadRow>(
            "INSERT INTO coach_threads (id, user_id, title, context_pillar) \
             VALUES ($1, $2, $3, $4) \
             RETURNING id, user_id, title, context_pillar, created_at, updated_at, last_message_at",
        )
        .bind(thread_id)
        .bind(user_id)
        .bind(title)
        .bind(context_pillar)
        .fetch_one(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.into_thread())
    }

    async fn list_threads(&self, user_id: Uuid) -> Result<Vec<CoachThread>, AiOrchestratorError> {
        let rows = sqlx::query_as::<_, ThreadRow>(
            "SELECT id, user_id, title, context_pillar, created_at, updated_at, last_message_at \
             FROM coach_threads WHERE user_id = $1 ORDER BY updated_at DESC, id DESC LIMIT 100",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(rows.into_iter().map(ThreadRow::into_thread).collect())
    }

    async fn get_thread(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
    ) -> Result<Option<CoachThread>, AiOrchestratorError> {
        let row = sqlx::query_as::<_, ThreadRow>(
            "SELECT id, user_id, title, context_pillar, created_at, updated_at, last_message_at \
             FROM coach_threads WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(thread_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(store_error)?;
        Ok(row.map(ThreadRow::into_thread))
    }

    async fn delete_thread(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
    ) -> Result<bool, AiOrchestratorError> {
        let result = sqlx::query("DELETE FROM coach_threads WHERE user_id = $1 AND id = $2")
            .bind(user_id)
            .bind(thread_id)
            .execute(&self.pool)
            .await
            .map_err(store_error)?;
        Ok(result.rows_affected() > 0)
    }

    async fn list_messages(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
        cursor: Option<&str>,
        limit: usize,
    ) -> Result<Option<CoachMessagePage>, AiOrchestratorError> {
        if self.get_thread(user_id, thread_id).await?.is_none() {
            return Ok(None);
        }
        let offset = cursor.map_or(Ok(0), decode_cursor)?;
        let fetch_limit = i64::try_from(limit.saturating_add(1))
            .map_err(|_| AiOrchestratorError::InvalidRequest("limit out of range".to_owned()))?;
        let offset_i64 = i64::try_from(offset)
            .map_err(|_| AiOrchestratorError::InvalidRequest("cursor out of range".to_owned()))?;
        let mut rows = sqlx::query_as::<_, MessageRow>(
            "SELECT id, thread_id, user_id, role, content, cards, client_message_id, \
                    tokens_in, tokens_out, created_at \
             FROM coach_messages WHERE user_id = $1 AND thread_id = $2 \
             ORDER BY created_at ASC, id ASC LIMIT $3 OFFSET $4",
        )
        .bind(user_id)
        .bind(thread_id)
        .bind(fetch_limit)
        .bind(offset_i64)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        let has_more = rows.len() > limit;
        if has_more {
            rows.truncate(limit);
        }
        let messages = rows
            .into_iter()
            .map(MessageRow::into_record)
            .collect::<Result<Vec<_>, _>>()?;
        let next_cursor = if has_more {
            offset.checked_add(limit).map(|next| encode_cursor(next))
        } else {
            None
        };
        Ok(Some(CoachMessagePage {
            messages,
            next_cursor,
        }))
    }

    async fn recent_messages(
        &self,
        user_id: Uuid,
        thread_id: Uuid,
        limit: usize,
    ) -> Result<Vec<CoachMessageRecord>, AiOrchestratorError> {
        let fetch_limit = i64::try_from(limit)
            .map_err(|_| AiOrchestratorError::InvalidRequest("limit out of range".to_owned()))?;
        let mut rows = sqlx::query_as::<_, MessageRow>(
            "SELECT id, thread_id, user_id, role, content, cards, client_message_id, \
                    tokens_in, tokens_out, created_at \
             FROM coach_messages WHERE user_id = $1 AND thread_id = $2 \
             ORDER BY created_at DESC, id DESC LIMIT $3",
        )
        .bind(user_id)
        .bind(thread_id)
        .bind(fetch_limit)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        rows.reverse();
        rows.into_iter()
            .map(MessageRow::into_record)
            .collect::<Result<Vec<_>, _>>()
    }

    async fn find_turn_by_client_message(
        &self,
        user_id: Uuid,
        client_message_id: &str,
    ) -> Result<Option<CoachTurn>, AiOrchestratorError> {
        let rows = sqlx::query_as::<_, MessageRow>(
            "SELECT id, thread_id, user_id, role, content, cards, client_message_id, \
                    tokens_in, tokens_out, created_at \
             FROM coach_messages WHERE user_id = $1 AND client_message_id = $2 \
             ORDER BY created_at ASC, id ASC",
        )
        .bind(user_id)
        .bind(client_message_id)
        .fetch_all(&self.pool)
        .await
        .map_err(store_error)?;
        let Some(first) = rows.first() else {
            return Ok(None);
        };
        let thread_id = first.thread_id;
        let Some(thread) = self.get_thread(user_id, thread_id).await? else {
            return Ok(None);
        };
        let mut user_message = None;
        let mut assistant_message = None;
        for row in rows {
            let record = row.into_record()?;
            match record.role {
                CoachRole::User => user_message = Some(record),
                CoachRole::Assistant => assistant_message = Some(record),
            }
        }
        Ok(Some(CoachTurn {
            thread,
            user_message,
            assistant_message,
        }))
    }

    async fn insert_message(
        &self,
        message: &NewCoachMessage,
    ) -> Result<CoachMessageRecord, AiOrchestratorError> {
        let id = Uuid::new_v4();
        let cards = serde_json::to_value(&message.cards).map_err(store_error)?;
        let tokens_in = tokens_i32(message.tokens_in, "tokens_in")?;
        let tokens_out = tokens_i32(message.tokens_out, "tokens_out")?;
        let mut tx = self.pool.begin().await.map_err(store_error)?;
        let created_at: DateTime<Utc> = sqlx::query_scalar(
            "INSERT INTO coach_messages \
             (id, user_id, thread_id, role, content, cards, client_message_id, tokens_in, tokens_out) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING created_at",
        )
        .bind(id)
        .bind(message.user_id)
        .bind(message.thread_id)
        .bind(message.role.as_str())
        .bind(&message.content)
        .bind(&cards)
        .bind(&message.client_message_id)
        .bind(tokens_in)
        .bind(tokens_out)
        .fetch_one(&mut *tx)
        .await
        .map_err(store_error)?;
        let touched = sqlx::query(
            "UPDATE coach_threads SET updated_at = NOW(), last_message_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(message.user_id)
        .bind(message.thread_id)
        .execute(&mut *tx)
        .await
        .map_err(store_error)?;
        if touched.rows_affected() == 0 {
            return Err(AiOrchestratorError::NotFound(
                "coach thread not found".to_owned(),
            ));
        }
        tx.commit().await.map_err(store_error)?;
        Ok(CoachMessageRecord {
            id,
            thread_id: message.thread_id,
            user_id: message.user_id,
            role: message.role,
            content: message.content.clone(),
            cards: message.cards.clone(),
            client_message_id: message.client_message_id.clone(),
            tokens_in: message.tokens_in,
            tokens_out: message.tokens_out,
            created_at,
        })
    }
}

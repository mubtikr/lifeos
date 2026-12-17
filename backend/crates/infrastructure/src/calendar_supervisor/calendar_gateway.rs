//! Two-way calendar gateway for the Calendar Supervisor (TASK-501).
//!
//! Busy blocks and ownership-tagged events come straight from the provider
//! adapter (`freebusy.query` / `list_events` without the extra reads of
//! `CalendarService::window`), while writes and owned-event deletions delegate
//! to the TASK-205B `CalendarService` (deterministic `lifeos_event_id` write +
//! Ownership Guardrail).

use std::sync::Arc;

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::calendar_supervisor::CalendarGateway;
use lifeos_application::connectors::calendar::{
    CalendarProvider, CalendarService, CalendarServiceError, ScheduledEvent,
};
use lifeos_domain::connectors::calendar::{BusyInterval, CalendarEvent};
use uuid::Uuid;

/// Composes provider reads with the CalendarService write/delete paths.
pub struct CalendarSupervisorCalendarGateway {
    provider: Arc<dyn CalendarProvider>,
    calendar: Arc<CalendarService>,
}

impl CalendarSupervisorCalendarGateway {
    /// Wraps the provider adapter and the calendar service.
    #[must_use]
    pub fn new(provider: Arc<dyn CalendarProvider>, calendar: Arc<CalendarService>) -> Self {
        Self { provider, calendar }
    }
}

#[async_trait]
impl CalendarGateway for CalendarSupervisorCalendarGateway {
    async fn busy(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<BusyInterval>, CalendarServiceError> {
        self.provider.freebusy_query(user_id, start, end).await
    }

    async fn events(
        &self,
        user_id: Uuid,
        start: DateTime<Utc>,
        end: DateTime<Utc>,
    ) -> Result<Vec<CalendarEvent>, CalendarServiceError> {
        self.provider.list_events(user_id, start, end).await
    }

    async fn write_approved(
        &self,
        user_id: Uuid,
        proposal_id: Uuid,
    ) -> Result<ScheduledEvent, CalendarServiceError> {
        self.calendar.schedule_proposal(user_id, proposal_id).await
    }

    async fn delete_owned_event(
        &self,
        user_id: Uuid,
        provider_event_id: &str,
    ) -> Result<(), CalendarServiceError> {
        self.calendar
            .delete_owned_event(user_id, provider_event_id)
            .await
    }
}

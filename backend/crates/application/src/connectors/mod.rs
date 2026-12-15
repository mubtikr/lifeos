//! Connector SDK use-case ports and service (Doc 03 External Integrations
//! §1–2; TASK-205A).

pub mod calendar;
pub mod error;
pub mod ports;
pub mod service;

pub use error::ConnectorServiceError;
pub use ports::{
    ConnectorAdapter, ConnectorAdapterFactory, ConnectorClock, ConnectorCredentials,
    ConnectorEvent, ConnectorEventPublisher, ConnectorRateLimiter, ConnectorRegistrationRepository,
    ConnectorWebhookCodec, ExternalTaskRecord, ExternalTaskRepository, NewExternalTask,
    RegistrationRef, SyncCursorStore, TokenVault, UpsertOutcome,
};
pub use service::{
    ConnectorPorts, ConnectorService, FocusLogInput, RegisterWorkspace, SyncSummary,
    WorkspaceSummary, MAX_FOCUS_LOG_SECS,
};

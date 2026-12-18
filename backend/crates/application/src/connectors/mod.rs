//! Connector SDK use-case ports and service (Doc 03 External Integrations
//! §1–2; TASK-205A).

pub mod calendar;
pub mod error;
pub mod ports;
pub mod service;

pub use error::ConnectorServiceError;
pub use ports::{
    ClickUpDiscovery, ClickUpDiscoveryPort, ClickUpListChoice, ClickUpOAuthPort, ClickUpOAuthToken,
    ClickUpTeamChoice, ConnectorAdapter, ConnectorAdapterFactory, ConnectorClock,
    ConnectorCredentials, ConnectorEvent, ConnectorEventPublisher, ConnectorRateLimiter,
    ConnectorRegistrationRepository, ConnectorWebhookCodec, ExternalTaskFilter, ExternalTaskPage,
    ExternalTaskRecord, ExternalTaskRepository, NewExternalTask, RegistrationMetadata,
    RegistrationRef, SyncCursorStore, TaskStatusFilter, TokenVault, UpsertOutcome,
    DEFAULT_TASK_PAGE_LIMIT, MAX_TASK_PAGE_LIMIT,
};
pub use service::{
    ClickUpConnectSelection, ClickUpOAuthStart, ConnectorPorts, ConnectorService, FocusLogInput,
    RegisterWorkspace, SyncSummary, WorkspaceSummary, MAX_FOCUS_LOG_SECS,
};

//! Ambient Sensory Ingestion Bus application layer (Doc 03 §5, Doc 06 §2.2).

pub mod audio;
pub mod livekit;
pub mod ports;
pub mod service;

pub use audio::InMemoryRawAudioBuffer;
pub use livekit::{IssuedRoomToken, LiveKitConfig};

pub use ports::{
    BriefRecord, CommitmentRecord, IngestEventRecord, IngestUtterance, InteractionRecord,
    MuteSchedule, NewCalendarProposal, NewCommitment, NewIngestEvent, NewMemoryFact,
    NewSensoryProposal, NoopSensoryEvents, PurgeCounts, RawAudioBuffer, RelationshipRecord,
    SensoryClock, SensoryDevice, SensoryEventSink, SensoryPreferences, SensoryProposalRecord,
    SensoryStore, SystemSensoryClock,
};
pub use service::{
    BriefView, IngestCommand, IngestOutcome, PreferencesCommand, PrivacyActionOutcome,
    RegisterDeviceCommand, SensoryDashboard, SensoryService, SpeakerProfileCommand,
    UpdateDeviceCommand, DEVICE_STATUSES, FORGET_WINDOW_MINUTES, MODALITIES,
};

//! Owned resource value objects (Doc 03 §5.2-1, Module 5 registry).

use rust_decimal::Decimal;

use super::error::KnowledgeError;

/// Maximum characters of an owned resource title.
pub const MAX_TITLE_CHARS: usize = 200;

/// Maximum characters of one topic tag.
pub const MAX_TOPIC_CHARS: usize = 80;

/// Maximum topic tags per resource.
pub const MAX_TOPICS: usize = 24;

/// The resource kinds Module 5 catalogs: books, courses, playlists, articles
/// and skills (Doc 03 §5.2-1, TASK-402A).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ItemType {
    /// Physical or digital book.
    Book,
    /// Purchased or included course.
    Course,
    /// Saved video/audio playlist.
    Playlist,
    /// Saved article or paper.
    Article,
    /// Verified skill.
    Skill,
}

impl ItemType {
    /// Every accepted item type.
    pub const ALL: [Self; 5] = [
        Self::Book,
        Self::Course,
        Self::Playlist,
        Self::Article,
        Self::Skill,
    ];

    /// The `knowledge_items.item_type` wire string.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Book => "book",
            Self::Course => "course",
            Self::Playlist => "playlist",
            Self::Article => "article",
            Self::Skill => "skill",
        }
    }

    /// Parses the wire string (case-insensitive).
    #[must_use]
    pub fn parse(raw: &str) -> Option<Self> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "book" => Some(Self::Book),
            "course" => Some(Self::Course),
            "playlist" => Some(Self::Playlist),
            "article" => Some(Self::Article),
            "skill" => Some(Self::Skill),
            _ => None,
        }
    }
}

/// Validates and trims a resource title: 1..=`MAX_TITLE_CHARS` characters.
pub fn validate_title(raw: &str) -> Result<String, KnowledgeError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.chars().count() > MAX_TITLE_CHARS {
        return Err(KnowledgeError::Validation(format!(
            "title needs 1–{MAX_TITLE_CHARS} characters"
        )));
    }
    Ok(trimmed.to_owned())
}

/// Normalizes topic tags: trimmed, lowercased, deduped and bounded.
pub fn normalize_topics(topics: &[String]) -> Result<Vec<String>, KnowledgeError> {
    let mut normalized: Vec<String> = Vec::new();
    for raw in topics {
        let lowered = raw.trim().to_lowercase();
        if lowered.is_empty() {
            continue;
        }
        if lowered.chars().count() > MAX_TOPIC_CHARS {
            return Err(KnowledgeError::Validation(format!(
                "a topic tag needs at most {MAX_TOPIC_CHARS} characters"
            )));
        }
        if !normalized.contains(&lowered) {
            normalized.push(lowered);
        }
    }
    if normalized.len() > MAX_TOPICS {
        return Err(KnowledgeError::Validation(format!(
            "at most {MAX_TOPICS} topic tags are allowed"
        )));
    }
    Ok(normalized)
}

/// Validates completion progress: 0..=100 percent.
pub fn validate_progress(progress_pct: Decimal) -> Result<Decimal, KnowledgeError> {
    if progress_pct.is_sign_negative() || progress_pct > Decimal::from(100) {
        return Err(KnowledgeError::Validation(
            "progress_pct must be between 0 and 100".to_owned(),
        ));
    }
    Ok(progress_pct)
}

//! Transactional email adapters: Resend, Brevo, and a logging dev sender.

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::auth::{AuthError, EmailSender};
use serde_json::json;

/// Which free-tier provider delivers the six-digit reset code.
#[derive(Debug, Clone, Copy)]
pub enum EmailProvider {
    /// Resend (`api.resend.com`).
    Resend,
    /// Brevo (`api.brevo.com`).
    Brevo,
}

/// HTTP email sender with explicit connect/read timeouts (Doc 06 §2.3.6).
pub struct HttpEmailSender {
    provider: EmailProvider,
    api_key: String,
    from: String,
    client: reqwest::Client,
}

impl HttpEmailSender {
    /// Builds a provider adapter.
    pub fn new(
        provider: EmailProvider,
        api_key: impl Into<String>,
        from: impl Into<String>,
    ) -> Result<Self, AuthError> {
        let client = reqwest::Client::builder()
            .connect_timeout(Duration::from_secs(5))
            .timeout(Duration::from_secs(10))
            .build()
            .map_err(|error| AuthError::Store(format!("email client: {error}")))?;
        Ok(Self {
            provider,
            api_key: api_key.into(),
            from: from.into(),
            client,
        })
    }

    fn endpoint(&self) -> &'static str {
        match self.provider {
            EmailProvider::Resend => "https://api.resend.com/emails",
            EmailProvider::Brevo => "https://api.brevo.com/v3/smtp/email",
        }
    }

    fn payload(&self, email: &str, code: &str) -> serde_json::Value {
        let text = format!(
            "Your LifeOS password reset code is {code}. It expires in 15 minutes. \
             If you did not request it, ignore this message."
        );
        match self.provider {
            EmailProvider::Resend => json!({
                "from": self.from,
                "to": [email],
                "subject": "LifeOS password reset code",
                "text": text,
            }),
            EmailProvider::Brevo => json!({
                "sender": {"email": self.from},
                "to": [{"email": email}],
                "subject": "LifeOS password reset code",
                "textContent": text,
            }),
        }
    }
}

#[async_trait]
impl EmailSender for HttpEmailSender {
    async fn send_reset_code(&self, email: &str, code: &str) -> Result<(), AuthError> {
        let request = match self.provider {
            EmailProvider::Resend => self.client.post(self.endpoint()).bearer_auth(&self.api_key),
            EmailProvider::Brevo => self
                .client
                .post(self.endpoint())
                .header("api-key", &self.api_key),
        };
        let response = request
            .json(&self.payload(email, code))
            .send()
            .await
            .map_err(|error| AuthError::Store(format!("email transport: {error}")))?;
        if !response.status().is_success() {
            return Err(AuthError::Store(format!(
                "email provider returned {}",
                response.status()
            )));
        }
        Ok(())
    }
}

/// Development sender: logs the code instead of spending a provider quota.
pub struct LoggingEmailSender;

#[async_trait]
impl EmailSender for LoggingEmailSender {
    async fn send_reset_code(&self, email: &str, code: &str) -> Result<(), AuthError> {
        tracing::info!(email, code, "password reset code (development sender)");
        Ok(())
    }
}

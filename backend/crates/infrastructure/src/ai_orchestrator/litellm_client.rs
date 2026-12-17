//! LiteLLM Proxy System 2 gateway (TASK-404; Doc 04 §3.1-22).
//!
//! OpenAI-compatible `POST {base}/v1/chat/completions` with the server-side
//! `LITELLM_MASTER_KEY` bearer, explicit connect/read timeouts and the shared
//! Laya circuit breaker (Doc 06 §2.3-6). `OPENCODE_API_KEY` is never read
//! here: it lives only in the LiteLLM proxy container.

use std::time::Duration;

use async_trait::async_trait;
use lifeos_application::ai_orchestrator::ports::{System2Gateway, System2Request, System2Response};
use lifeos_domain::ai_orchestrator::cards::split_cards;
use lifeos_domain::ai_orchestrator::error::AiOrchestratorError;
use reqwest::Client;
use serde::{Deserialize, Serialize};

use crate::laya::circuit_breaker::{BreakerConfig, CircuitBreaker};

/// Configuration for the LiteLLM gateway client.
#[derive(Debug, Clone)]
pub struct LiteLlmClientConfig {
    /// LiteLLM proxy origin (`http://lifeos-litellm:4000`).
    pub base_url: String,
    /// `LITELLM_MASTER_KEY` bearer sent to the proxy.
    pub master_key: String,
    /// Outbound timeout per completion.
    pub timeout: Duration,
    /// Circuit-breaker tuning.
    pub breaker: BreakerConfig,
}

/// Typed client over the self-hosted LiteLLM proxy.
pub struct LiteLlmClient {
    http: Client,
    base_url: String,
    master_key: String,
    breaker: CircuitBreaker,
}

impl LiteLlmClient {
    /// Builds the client (explicit connect/read timeouts + breaker).
    pub fn new(config: LiteLlmClientConfig) -> Result<Self, AiOrchestratorError> {
        let http = Client::builder()
            .timeout(config.timeout)
            .connect_timeout(config.timeout / 2)
            .build()
            .map_err(|error| AiOrchestratorError::Gateway(error.to_string()))?;
        Ok(Self {
            http,
            base_url: config.base_url.trim_end_matches('/').to_owned(),
            master_key: config.master_key,
            breaker: CircuitBreaker::new(config.breaker),
        })
    }
}

#[derive(Serialize)]
struct ChatMessageBody<'a> {
    role: &'a str,
    content: &'a str,
}

#[derive(Serialize)]
struct FunctionBody<'a> {
    name: &'a str,
    description: &'a str,
    parameters: &'a serde_json::Value,
}

#[derive(Serialize)]
struct ToolBody<'a> {
    #[serde(rename = "type")]
    kind: &'static str,
    function: FunctionBody<'a>,
}

#[derive(Serialize)]
struct ChatCompletionRequest<'a> {
    model: &'a str,
    messages: Vec<ChatMessageBody<'a>>,
    #[serde(skip_serializing_if = "Vec::is_empty")]
    tools: Vec<ToolBody<'a>>,
}

#[derive(Deserialize, Default)]
struct Usage {
    #[serde(default)]
    prompt_tokens: u32,
    #[serde(default)]
    completion_tokens: u32,
}

#[derive(Deserialize)]
struct ResponseMessage {
    #[serde(default)]
    content: Option<String>,
}

#[derive(Deserialize)]
struct Choice {
    message: ResponseMessage,
}

#[derive(Deserialize)]
struct ChatCompletionResponse {
    choices: Vec<Choice>,
    #[serde(default)]
    usage: Option<Usage>,
}

#[async_trait]
impl System2Gateway for LiteLlmClient {
    async fn complete(
        &self,
        request: System2Request,
    ) -> Result<System2Response, AiOrchestratorError> {
        self.breaker
            .allow()
            .await
            .map_err(|error| AiOrchestratorError::Gateway(error.to_string()))?;
        let body = ChatCompletionRequest {
            model: &request.model,
            messages: request
                .messages
                .iter()
                .map(|message| ChatMessageBody {
                    role: message.role.as_str(),
                    content: &message.content,
                })
                .collect(),
            tools: request
                .tools
                .iter()
                .map(|tool| ToolBody {
                    kind: "function",
                    function: FunctionBody {
                        name: &tool.name,
                        description: &tool.description,
                        parameters: &tool.input_schema,
                    },
                })
                .collect(),
        };
        let response = self
            .http
            .post(format!("{}/v1/chat/completions", self.base_url))
            .bearer_auth(&self.master_key)
            .json(&body)
            .send()
            .await;
        let parsed = match response {
            Err(error) if error.is_timeout() => {
                Err(AiOrchestratorError::Gateway("timeout".to_owned()))
            }
            Err(error) => Err(AiOrchestratorError::Gateway(error.to_string())),
            Ok(response) if !response.status().is_success() => Err(AiOrchestratorError::Gateway(
                format!("litellm returned {}", response.status()),
            )),
            Ok(response) => response
                .json::<ChatCompletionResponse>()
                .await
                .map_err(|error| {
                    AiOrchestratorError::Gateway(format!("invalid response: {error}"))
                }),
        };
        self.breaker.record(parsed.is_ok()).await;
        let parsed = parsed?;
        let choice = parsed.choices.into_iter().next().ok_or_else(|| {
            AiOrchestratorError::Gateway("litellm returned no choices".to_owned())
        })?;
        let content = choice.message.content.unwrap_or_default();
        let (text, cards) = split_cards(&content);
        let usage = parsed.usage.unwrap_or_default();
        Ok(System2Response {
            text,
            cards,
            tokens_in: usage.prompt_tokens,
            tokens_out: usage.completion_tokens,
        })
    }
}

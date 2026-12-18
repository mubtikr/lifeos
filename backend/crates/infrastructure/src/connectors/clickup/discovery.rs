//! Guided ClickUp connect helpers (T-API-05 A5/A9): personal-token discovery
//! of teams/spaces/lists and the ClickUp OAuth2 authorization-code flow.
//! Secrets are read from request input or environment and never logged.

use async_trait::async_trait;
use lifeos_application::connectors::{
    ClickUpDiscovery, ClickUpDiscoveryPort, ClickUpListChoice, ClickUpOAuthPort, ClickUpOAuthToken,
    ClickUpTeamChoice, ConnectorServiceError,
};
use lifeos_domain::connectors::NetError;
use reqwest::{Client, Url};
use serde_json::Value;

use super::client::ClickUpConfig;

/// HTTP-backed ClickUp personal-token discovery.
pub struct HttpClickUpDiscovery {
    base_url: String,
    request_timeout: std::time::Duration,
}

impl HttpClickUpDiscovery {
    /// Builds discovery from the shared ClickUp HTTP configuration.
    #[must_use]
    pub fn new(config: &ClickUpConfig) -> Self {
        Self {
            base_url: config.base_url.trim_end_matches('/').to_owned(),
            request_timeout: config.request_timeout,
        }
    }

    fn client(&self) -> Result<Client, ConnectorServiceError> {
        Client::builder()
            .timeout(self.request_timeout)
            .build()
            .map_err(|error| ConnectorServiceError::Net(NetError::Transport(error.to_string())))
    }

    async fn get_json(
        &self,
        client: &Client,
        api_token: &str,
        path: &str,
    ) -> Result<Value, ConnectorServiceError> {
        let url = format!("{}{}", self.base_url, path);
        let response = client
            .get(&url)
            .header("Authorization", api_token)
            .send()
            .await
            .map_err(|error| map_reqwest(&error))?;
        let status = response.status();
        if !status.is_success() {
            return Err(ConnectorServiceError::Net(NetError::Status {
                status: status.as_u16(),
            }));
        }
        response.json::<Value>().await.map_err(|error| {
            ConnectorServiceError::Net(NetError::InvalidResponse(error.to_string()))
        })
    }
}

#[async_trait]
impl ClickUpDiscoveryPort for HttpClickUpDiscovery {
    async fn discover(&self, api_token: &str) -> Result<ClickUpDiscovery, ConnectorServiceError> {
        let client = self.client()?;
        let team_value = self.get_json(&client, api_token, "/team").await?;
        let teams = parse_teams(&team_value)?;
        let mut lists = Vec::new();
        for team in &teams {
            let spaces_value = self
                .get_json(&client, api_token, &format!("/team/{}/space", team.id))
                .await?;
            let spaces = parse_spaces(&spaces_value);
            for (space_id, space_name) in spaces {
                let lists_value = self
                    .get_json(&client, api_token, &format!("/space/{space_id}/list"))
                    .await?;
                lists.extend(parse_lists(&lists_value, &team.id, space_name.as_ref()));
            }
        }
        Ok(ClickUpDiscovery { teams, lists })
    }
}

fn parse_teams(value: &Value) -> Result<Vec<ClickUpTeamChoice>, ConnectorServiceError> {
    let array = value
        .get("teams")
        .and_then(Value::as_array)
        .ok_or_else(|| {
            ConnectorServiceError::Net(NetError::InvalidResponse(
                "ClickUp /team response is missing teams".to_owned(),
            ))
        })?;
    Ok(array
        .iter()
        .filter_map(|team| {
            let id = value_string(team, "id")?;
            let name = value_string(team, "name").unwrap_or_else(|| id.clone());
            Some(ClickUpTeamChoice { id, name })
        })
        .collect())
}

fn parse_spaces(value: &Value) -> Vec<(String, Option<String>)> {
    value
        .get("spaces")
        .and_then(Value::as_array)
        .map(|spaces| {
            spaces
                .iter()
                .filter_map(|space| {
                    let id = value_string(space, "id")?;
                    let name = value_string(space, "name");
                    Some((id, name))
                })
                .collect()
        })
        .unwrap_or_default()
}

fn parse_lists(
    value: &Value,
    team_id: &str,
    space_name: Option<&String>,
) -> Vec<ClickUpListChoice> {
    value
        .get("lists")
        .and_then(Value::as_array)
        .map(|lists| {
            lists
                .iter()
                .filter_map(|list| {
                    let id = value_string(list, "id")?;
                    let name = value_string(list, "name").unwrap_or_else(|| id.clone());
                    Some(ClickUpListChoice {
                        id,
                        name,
                        team_id: team_id.to_owned(),
                        space_name: space_name.cloned(),
                    })
                })
                .collect()
        })
        .unwrap_or_default()
}

fn value_string(value: &Value, key: &str) -> Option<String> {
    match value.get(key)? {
        Value::String(text) if !text.trim().is_empty() => Some(text.trim().to_owned()),
        Value::Number(number) => Some(number.to_string()),
        _ => None,
    }
}

/// HTTP ClickUp OAuth2 authorization-code client.
pub struct HttpClickUpOAuth {
    config: ClickUpConfig,
    client_id: Option<String>,
    client_secret: Option<String>,
    authorize_url: String,
}

impl HttpClickUpOAuth {
    /// Builds the OAuth client from connector settings.
    #[must_use]
    pub fn new(
        config: ClickUpConfig,
        client_id: Option<String>,
        client_secret: Option<String>,
        authorize_url: impl Into<String>,
    ) -> Self {
        Self {
            config,
            client_id: client_id
                .map(|value| value.trim().to_owned())
                .filter(|value| !value.is_empty()),
            client_secret: client_secret
                .map(|value| value.trim().to_owned())
                .filter(|value| !value.is_empty()),
            authorize_url: authorize_url.into(),
        }
    }
}

#[async_trait]
impl ClickUpOAuthPort for HttpClickUpOAuth {
    fn authorization_url(
        &self,
        state: &str,
        redirect_uri: &str,
    ) -> Result<String, ConnectorServiceError> {
        let client_id = self.client_id.as_deref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup oauth client is not configured on this instance".to_owned(),
            )
        })?;
        let url = Url::parse_with_params(
            &self.authorize_url,
            &[
                ("client_id", client_id),
                ("redirect_uri", redirect_uri),
                ("state", state),
            ],
        )
        .map_err(|error| {
            ConnectorServiceError::Validation(format!("invalid redirect_uri: {error}"))
        })?;
        Ok(url.to_string())
    }

    async fn exchange_code(&self, code: &str) -> Result<ClickUpOAuthToken, ConnectorServiceError> {
        let client_id = self.client_id.as_deref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup oauth client is not configured on this instance".to_owned(),
            )
        })?;
        let client_secret = self.client_secret.as_deref().ok_or_else(|| {
            ConnectorServiceError::Unavailable(
                "clickup oauth client is not configured on this instance".to_owned(),
            )
        })?;
        let client = Client::builder()
            .timeout(self.config.request_timeout)
            .build()
            .map_err(|error| ConnectorServiceError::Net(NetError::Transport(error.to_string())))?;
        let url = format!("{}/oauth/token", self.config.base_url.trim_end_matches('/'));
        let response = client
            .post(&url)
            .json(&serde_json::json!({
                "client_id": client_id,
                "client_secret": client_secret,
                "code": code,
            }))
            .send()
            .await
            .map_err(|error| map_reqwest(&error))?;
        let status = response.status();
        if !status.is_success() {
            return Err(ConnectorServiceError::Net(NetError::Status {
                status: status.as_u16(),
            }));
        }
        let payload: Value = response.json().await.map_err(|error| {
            ConnectorServiceError::Net(NetError::InvalidResponse(error.to_string()))
        })?;
        let access_token = payload
            .get("access_token")
            .and_then(Value::as_str)
            .map(str::trim)
            .filter(|token| !token.is_empty())
            .map(str::to_owned)
            .ok_or_else(|| {
                ConnectorServiceError::Net(NetError::InvalidResponse(
                    "ClickUp oauth response is missing access_token".to_owned(),
                ))
            })?;
        Ok(ClickUpOAuthToken { access_token })
    }
}

fn map_reqwest(error: &reqwest::Error) -> ConnectorServiceError {
    if error.is_timeout() {
        ConnectorServiceError::Net(NetError::Timeout)
    } else {
        ConnectorServiceError::Net(NetError::Transport(error.to_string()))
    }
}

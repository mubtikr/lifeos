//! Pluggable market-valuation providers: Bright Data Web MCP and Apify MCP
//! actors (facebook-marketplace-scraper, alien_force/dubizzle-listings-scraper)
//! configured for the $0/month free tier (TASK-503A; Doc 03 §4.5).

use std::env;

use async_trait::async_trait;
use lifeos_application::assets::ports::{MarketQuery, MarketValuationProvider};
use lifeos_application::assets::AssetError;
use lifeos_domain::assets::{AssetClass, MarketListing};
use reqwest::Client;
use rust_decimal::Decimal;
use serde_json::{json, Value};

const APIFY_BASE: &str = "https://api.apify.com/v2/acts";
const APIFY_DUBIZZLE_ACTOR: &str = "alien_force~dubizzle-listings-scraper";
const APIFY_FACEBOOK_ACTOR: &str = "scrapehero~facebook-marketplace-scraper";

/// Environment-driven configuration for the composite valuation provider.
#[derive(Debug, Clone, Default)]
pub struct MarketProviderConfig {
    /// Apify API token (`APIFY_TOKEN`), never logged.
    pub apify_token: Option<String>,
    /// Optional Apify Dubizzle actor override (`APIFY_DUBIZZLE_ACTOR`).
    pub apify_dubizzle_actor: Option<String>,
    /// Optional Apify Facebook Marketplace actor override (`APIFY_FACEBOOK_ACTOR`).
    pub apify_facebook_actor: Option<String>,
    /// Bright Data API token (`BRIGHTDATA_API_TOKEN`), never logged.
    pub brightdata_token: Option<String>,
    /// Bright Data Web MCP / dataset endpoint (`BRIGHTDATA_MCP_URL`).
    pub brightdata_url: Option<String>,
}

impl MarketProviderConfig {
    /// Reads provider configuration from environment variable names only.
    #[must_use]
    pub fn from_env() -> Self {
        let non_empty = |key: &str| env::var(key).ok().filter(|value| !value.trim().is_empty());
        Self {
            apify_token: non_empty("APIFY_TOKEN"),
            apify_dubizzle_actor: non_empty("APIFY_DUBIZZLE_ACTOR"),
            apify_facebook_actor: non_empty("APIFY_FACEBOOK_ACTOR"),
            brightdata_token: non_empty("BRIGHTDATA_API_TOKEN"),
            brightdata_url: non_empty("BRIGHTDATA_MCP_URL"),
        }
    }

    /// True when at least one provider is configured.
    #[must_use]
    pub const fn is_configured(&self) -> bool {
        self.apify_token.is_some() || self.brightdata_url.is_some()
    }
}

/// Provider that tries Bright Data Web MCP first, then Apify actors.
pub struct CompositeMarketValuationProvider {
    http: Client,
    config: MarketProviderConfig,
}

impl CompositeMarketValuationProvider {
    /// Builds from explicit configuration.
    #[must_use]
    pub fn new(config: MarketProviderConfig) -> Self {
        let http = Client::builder()
            .timeout(std::time::Duration::from_secs(25))
            .build()
            .unwrap_or_else(|_| Client::new());
        Self { http, config }
    }

    /// Builds using environment configuration.
    #[must_use]
    pub fn from_env() -> Self {
        Self::new(MarketProviderConfig::from_env())
    }

    /// Returns false when no provider is configured; callers then get a
    /// typed `valuation_unavailable` error instead of fabricated data.
    #[must_use]
    pub const fn is_configured(&self) -> bool {
        self.config.is_configured()
    }

    async fn fetch_brightdata(
        &self,
        query: &MarketQuery,
    ) -> Result<Vec<MarketListing>, AssetError> {
        let (Some(url), Some(token)) = (
            self.config.brightdata_url.as_deref(),
            self.config.brightdata_token.as_deref(),
        ) else {
            return Ok(Vec::new());
        };
        let body = json!({
            "query": query_text(query),
            "asset_class": query.asset_class.as_str(),
            "country": "EG",
            "max_results": 30,
        });
        let response = self
            .http
            .post(url)
            .bearer_auth(token)
            .json(&body)
            .send()
            .await
            .map_err(|error| AssetError::ValuationUnavailable(safe_reqwest(&error)))?;
        if !response.status().is_success() {
            return Err(AssetError::ValuationUnavailable(format!(
                "bright data returned HTTP {}",
                response.status().as_u16()
            )));
        }
        let payload: Value = response
            .json()
            .await
            .map_err(|error| AssetError::ValuationUnavailable(safe_reqwest(&error)))?;
        Ok(parse_listings_payload(&payload))
    }

    async fn fetch_apify(&self, query: &MarketQuery) -> Result<Vec<MarketListing>, AssetError> {
        let Some(token) = self.config.apify_token.as_deref() else {
            return Ok(Vec::new());
        };
        let dubizzle_actor = self
            .config
            .apify_dubizzle_actor
            .as_deref()
            .unwrap_or(APIFY_DUBIZZLE_ACTOR);
        let facebook_actor = self
            .config
            .apify_facebook_actor
            .as_deref()
            .unwrap_or(APIFY_FACEBOOK_ACTOR);
        let actors: Vec<&str> = match query.asset_class {
            AssetClass::Vehicle | AssetClass::RealEstate => vec![dubizzle_actor, facebook_actor],
            _ => vec![facebook_actor, dubizzle_actor],
        };
        let mut merged = Vec::new();
        let mut last_error: Option<String> = None;
        for actor in actors {
            let url = format!("{APIFY_BASE}/{actor}/run-sync-get-dataset-items");
            let input = apify_input(query);
            let response = self
                .http
                .post(&url)
                .bearer_auth(token)
                .json(&input)
                .send()
                .await;
            match response {
                Ok(response) if response.status().is_success() => {
                    match response.json::<Value>().await {
                        Ok(payload) => merged.extend(parse_listings_payload(&payload)),
                        Err(error) => last_error = Some(safe_reqwest(&error)),
                    }
                }
                Ok(response) => {
                    last_error = Some(format!(
                        "apify actor {actor} returned HTTP {}",
                        response.status().as_u16()
                    ));
                }
                Err(error) => last_error = Some(safe_reqwest(&error)),
            }
            if !merged.is_empty() {
                break;
            }
        }
        if merged.is_empty() {
            if let Some(error) = last_error {
                return Err(AssetError::ValuationUnavailable(error));
            }
        }
        Ok(merged)
    }
}

#[async_trait]
impl MarketValuationProvider for CompositeMarketValuationProvider {
    async fn fetch_listings(&self, query: &MarketQuery) -> Result<Vec<MarketListing>, AssetError> {
        if !self.config.is_configured() {
            return Err(AssetError::ValuationUnavailable(
                "no market valuation provider configured; set APIFY_TOKEN or BRIGHTDATA_MCP_URL"
                    .to_owned(),
            ));
        }
        let mut listings = Vec::new();
        let mut errors = Vec::new();
        if self.config.brightdata_url.is_some() && self.config.brightdata_token.is_some() {
            match self.fetch_brightdata(query).await {
                Ok(items) => listings.extend(items),
                Err(error) => errors.push(error.to_string()),
            }
        }
        if listings.is_empty() && self.config.apify_token.is_some() {
            match self.fetch_apify(query).await {
                Ok(items) => listings.extend(items),
                Err(error) => errors.push(error.to_string()),
            }
        }
        if listings.is_empty() && !errors.is_empty() {
            return Err(AssetError::ValuationUnavailable(errors.join("; ")));
        }
        Ok(listings)
    }
}

/// Provider used in tests and local environments without credentials; never
/// fabricates market data.
pub struct UnconfiguredMarketValuationProvider;

#[async_trait]
impl MarketValuationProvider for UnconfiguredMarketValuationProvider {
    async fn fetch_listings(&self, _query: &MarketQuery) -> Result<Vec<MarketListing>, AssetError> {
        Err(AssetError::ValuationUnavailable(
            "no market valuation provider configured; set APIFY_TOKEN or BRIGHTDATA_MCP_URL"
                .to_owned(),
        ))
    }
}

fn safe_reqwest(error: &reqwest::Error) -> String {
    if error.is_timeout() {
        "market request timed out".to_owned()
    } else if error.is_connect() {
        "market provider connection failed".to_owned()
    } else {
        "market provider request failed".to_owned()
    }
}

fn query_text(query: &MarketQuery) -> String {
    let mut parts = Vec::new();
    if let Some(make) = query.make.as_deref() {
        parts.push(make.to_owned());
    }
    if let Some(model) = query.model.as_deref() {
        parts.push(model.to_owned());
    }
    if let Some(year) = query.year {
        parts.push(year.to_string());
    }
    if parts.is_empty() {
        if let Some(name) = query.metadata.get("name").and_then(Value::as_str) {
            parts.push(name.to_owned());
        } else {
            parts.push(query.asset_class.as_str().replace('_', " "));
        }
    }
    if let Some(city) = query.metadata.get("city").and_then(Value::as_str) {
        parts.push(city.to_owned());
    }
    parts.join(" ")
}

fn apify_input(query: &MarketQuery) -> Value {
    let text = query_text(query);
    json!({
        "search": text,
        "query": text,
        "keyword": text,
        "country": "EG",
        "location": "Egypt",
        "maxItems": 30,
        "maxResults": 30,
        "limit": 30,
    })
}

/// Parses flexible Bright Data / Apify item arrays into market listings.
#[must_use]
pub fn parse_listings_payload(payload: &Value) -> Vec<MarketListing> {
    let items: Vec<&Value> = if let Some(array) = payload.as_array() {
        array.iter().collect()
    } else if let Some(array) = payload
        .get("items")
        .or_else(|| payload.get("data"))
        .or_else(|| payload.get("results"))
        .or_else(|| payload.get("listings"))
        .and_then(Value::as_array)
    {
        array.iter().collect()
    } else if let Some(nested) = payload.get("data").and_then(|data| data.get("items")) {
        nested
            .as_array()
            .map(|array| array.iter().collect())
            .unwrap_or_default()
    } else {
        Vec::new()
    };
    items.into_iter().filter_map(parse_item).collect()
}

fn parse_item(item: &Value) -> Option<MarketListing> {
    let title = string_field(item, &["title", "name", "headline"])
        .or_else(|| {
            item.get("data")
                .and_then(|data| string_field(data, &["title", "name"]))
        })
        .unwrap_or_default();
    let description = string_field(item, &["description", "body", "snippet"]).unwrap_or_default();
    let raw_price = price_field(item)?;
    let url = string_field(
        item,
        &[
            "url",
            "link",
            "listingUrl",
            "listing_url",
            "permalink",
            "detailsUrl",
        ],
    );
    let source = url
        .as_deref()
        .and_then(host_of)
        .or_else(|| string_field(item, &["source", "platform"]));
    Some(MarketListing {
        title,
        description,
        raw_price,
        url,
        source,
    })
}

fn host_of(url: &str) -> Option<String> {
    url.split("://")
        .nth(1)
        .unwrap_or(url)
        .split('/')
        .next()
        .map(str::to_owned)
        .filter(|host| !host.is_empty())
}

fn string_field(value: &Value, keys: &[&str]) -> Option<String> {
    for key in keys {
        if let Some(text) = value.get(*key).and_then(Value::as_str) {
            let trimmed = text.trim();
            if !trimmed.is_empty() {
                return Some(trimmed.to_owned());
            }
        }
    }
    None
}

fn price_field(item: &Value) -> Option<Decimal> {
    for key in [
        "price",
        "raw_price",
        "amount",
        "priceValue",
        "price_value",
        "priceEGP",
        "price_egp",
    ] {
        if let Some(value) = item.get(key) {
            if let Some(parsed) = parse_price_value(value) {
                return Some(parsed);
            }
        }
    }
    None
}

fn parse_price_value(value: &Value) -> Option<Decimal> {
    match value {
        Value::Number(number) => number
            .as_f64()
            .and_then(Decimal::from_f64_retain)
            .or_else(|| number.as_i64().map(Decimal::from))
            .or_else(|| number.as_u64().map(Decimal::from)),
        Value::String(text) => parse_price_text(text),
        Value::Object(map) => {
            for key in ["amount", "value", "raw_price", "price"] {
                if let Some(found) = map.get(key).and_then(parse_price_value) {
                    return Some(found);
                }
            }
            None
        }
        _ => None,
    }
}

fn parse_price_text(text: &str) -> Option<Decimal> {
    let normalized = text
        .replace([',', '٬', ' '], "")
        .replace("EGP", "")
        .replace("egp", "")
        .replace("ج.م", "")
        .replace("جنيه", "");
    let digits: String = normalized
        .chars()
        .filter(|ch| ch.is_ascii_digit() || *ch == '.')
        .collect();
    if digits.is_empty() {
        return None;
    }
    digits.parse::<Decimal>().ok()
}

#[cfg(test)]
#[allow(clippy::expect_used, clippy::unwrap_used, clippy::panic)]
mod tests {
    use super::*;

    #[test]
    fn parses_dubizzle_and_facebook_payloads() {
        let payload = json!({
            "items": [
                {
                    "title": "Speranza A113 2012 فابريكا",
                    "description": "كاش",
                    "price": "265,000 EGP",
                    "url": "https://www.dubizzle.com.eg/en/ad/1",
                },
                {
                    "name": "Speranza A113",
                    "price": {"amount": 245_000, "currency": "EGP"},
                    "link": "https://www.facebook.com/marketplace/item/2",
                },
                {
                    "name": "A113 مقدم 65000 وقسط شهري",
                    "raw_price": 65000,
                    "permalink": "https://www.dubizzle.com.eg/en/ad/3",
                }
            ]
        });
        let listings = parse_listings_payload(&payload);
        assert_eq!(listings.len(), 3);
        assert_eq!(listings[0].raw_price, Decimal::from(265_000));
        assert_eq!(listings[1].raw_price, Decimal::from(245_000));
        assert_eq!(listings[1].source.as_deref(), Some("www.facebook.com"));
        let band = lifeos_domain::assets::sanitize_market_listings(&listings).unwrap();
        assert_eq!(band.low, Decimal::from(245_000));
        assert_eq!(band.median, Decimal::from(255_000));
        assert_eq!(band.high, Decimal::from(265_000));
        assert_eq!(band.rejected_count, 1);
    }

    #[test]
    fn parses_top_level_array() {
        let payload = json!([
            {"title": "Speranza A113 2012", "price": 123_456, "url": "https://dubizzle.com.eg/x"},
            {"title": "Speranza A113 2012", "price": 245_000, "url": "https://dubizzle.com.eg/y"}
        ]);
        let listings = parse_listings_payload(&payload);
        assert_eq!(listings.len(), 2);
        let band = lifeos_domain::assets::sanitize_market_listings(&listings).unwrap();
        assert_eq!(band.sample_count, 1);
        assert_eq!(band.rejected_count, 1);
    }
}

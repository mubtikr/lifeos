//! SSRF & cross-host redirect guard for remote MCP endpoints (Doc 03 §4.4-12).
//!
//! Pure functions: callers resolve hostnames (async DNS lives in
//! infrastructure) and pass the resolved addresses to [`validate_resolved_ips`].
//! Loopback, RFC 1918 private, link-local, carrier-grade NAT and unique-local
//! addresses are blocked unless the server is explicitly marked
//! `trusted_local` (Doc 03 §4.4-12: "unless explicitly marked as a trusted
//! local LAN/VPN endpoint").

use std::net::IpAddr;

use super::error::McpHubError;

/// Whether a server may reach private / loopback addresses.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum HostPolicy {
    /// Public internet only (default).
    Standard,
    /// Operator opted this server into local LAN/VPN endpoints.
    TrustedLocal,
}

/// True when `ip` is loopback, private, link-local, CGNAT or unique-local.
/// IPv4-mapped IPv6 addresses are unwrapped before classification.
#[must_use]
pub fn is_blocked_ip(ip: IpAddr) -> bool {
    let ip = match ip {
        IpAddr::V6(v6) => v6.to_ipv4_mapped().map_or(IpAddr::V6(v6), IpAddr::V4),
        IpAddr::V4(v4) => IpAddr::V4(v4),
    };
    match ip {
        IpAddr::V4(v4) => {
            v4.is_loopback()
                || v4.is_private()
                || v4.is_link_local()
                || v4.is_broadcast()
                || v4.is_unspecified()
                || v4.is_multicast()
                || (v4.octets()[0] == 100 && (64..=127).contains(&v4.octets()[1]))
        }
        IpAddr::V6(v6) => {
            v6.is_loopback()
                || v6.is_unspecified()
                || v6.is_unique_local()
                || v6.is_unicast_link_local()
                || v6.is_multicast()
        }
    }
}

/// Validates a literal host string before any DNS lookup. Hostnames pass here
/// (they are validated after resolution); literal IPs and `localhost` are
/// decided immediately.
///
/// # Errors
///
/// [`McpHubError::SsrfBlocked`] when a literal host is blocked by `policy`.
pub fn validate_host_literal(host: &str, policy: HostPolicy) -> Result<(), McpHubError> {
    let trimmed = host.trim().trim_start_matches('[').trim_end_matches(']');
    if policy == HostPolicy::TrustedLocal {
        return Ok(());
    }
    if trimmed.eq_ignore_ascii_case("localhost") {
        return Err(McpHubError::SsrfBlocked {
            host: trimmed.to_owned(),
        });
    }
    if let Ok(ip) = trimmed.parse::<IpAddr>() {
        if is_blocked_ip(ip) {
            return Err(McpHubError::SsrfBlocked {
                host: trimmed.to_owned(),
            });
        }
    }
    Ok(())
}

/// Validates every DNS-resolved address of the endpoint host.
///
/// # Errors
///
/// [`McpHubError::SsrfBlocked`] when any resolved address is blocked and the
/// server is not `TrustedLocal`.
pub fn validate_resolved_ips(
    host: &str,
    ips: &[IpAddr],
    policy: HostPolicy,
) -> Result<(), McpHubError> {
    if policy == HostPolicy::TrustedLocal {
        return Ok(());
    }
    if ips.is_empty() {
        return Err(McpHubError::InvalidConfig(format!(
            "endpoint host '{host}' did not resolve"
        )));
    }
    if ips.iter().any(|ip| is_blocked_ip(*ip)) {
        return Err(McpHubError::SsrfBlocked {
            host: host.to_owned(),
        });
    }
    Ok(())
}

/// Parses a remote endpoint URL and returns its host + whether it is http(s).
///
/// # Errors
///
/// [`McpHubError::InvalidConfig`] when the URL is missing a scheme or host.
pub fn parse_endpoint(endpoint: &str) -> Result<(String, u16), McpHubError> {
    let trimmed = endpoint.trim();
    let (scheme, rest) = trimmed
        .split_once("://")
        .ok_or_else(|| McpHubError::InvalidConfig("endpoint must be an absolute URL".to_owned()))?;
    if !matches!(scheme.to_ascii_lowercase().as_str(), "http" | "https") {
        return Err(McpHubError::InvalidConfig(
            "endpoint must use http or https".to_owned(),
        ));
    }
    let authority = rest.split('/').next().unwrap_or_default();
    if authority.is_empty() {
        return Err(McpHubError::InvalidConfig(
            "endpoint URL has no host".to_owned(),
        ));
    }
    let host_port = authority.rsplit('@').next().unwrap_or(authority);
    let default_port = if scheme.eq_ignore_ascii_case("https") {
        443
    } else {
        80
    };
    if let Some(stripped) = host_port.strip_prefix('[') {
        // IPv6 literal: [addr]:port
        let (host, port) = stripped
            .split_once(']')
            .ok_or_else(|| McpHubError::InvalidConfig("malformed IPv6 endpoint host".to_owned()))?;
        let port = port
            .strip_prefix(':')
            .and_then(|value| value.parse::<u16>().ok())
            .unwrap_or(default_port);
        return Ok((host.to_owned(), port));
    }
    match host_port.split_once(':') {
        Some((host, port)) => {
            let port = port.parse::<u16>().map_err(|_| {
                McpHubError::InvalidConfig(format!("invalid endpoint port '{port}'"))
            })?;
            Ok((host.to_owned(), port))
        }
        None => Ok((host_port.to_owned(), default_port)),
    }
}

/// Decides whether a redirect from `original_host` to `next_host` may be
/// followed. Cross-host redirects are always refused so an auth header can
/// never be forwarded to another origin (Doc 03 §4.4-12).
#[must_use]
pub fn redirect_policy_decision(original_host: &str, next_host: &str, policy: HostPolicy) -> bool {
    if !original_host.eq_ignore_ascii_case(next_host) {
        return false;
    }
    validate_host_literal(next_host, policy).is_ok()
}

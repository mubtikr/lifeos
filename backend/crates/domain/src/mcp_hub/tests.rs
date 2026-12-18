#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::net::{IpAddr, Ipv4Addr, Ipv6Addr};

use serde_json::json;
use uuid::Uuid;

use super::*;
use crate::ai_orchestrator::cards::CoachCard;

#[test]
fn ssrf_guard_blocks_loopback_private_and_link_local_hosts_unless_trusted_local() {
    for blocked in [
        "127.0.0.1",
        "10.0.0.5",
        "172.16.4.2",
        "192.168.1.20",
        "169.254.169.254",
        "::1",
        "fc00::1",
        "fe80::1",
        "localhost",
    ] {
        assert!(
            matches!(
                validate_host_literal(blocked, HostPolicy::Standard),
                Err(McpHubError::SsrfBlocked { .. })
            ),
            "{blocked} must be blocked"
        );
        assert!(
            validate_host_literal(blocked, HostPolicy::TrustedLocal).is_ok(),
            "{blocked} allowed when trusted_local"
        );
    }
    assert!(validate_host_literal("mcp.chess.com", HostPolicy::Standard).is_ok());
    assert!(is_blocked_ip(IpAddr::V4(Ipv4Addr::new(127, 0, 0, 1))));
    assert!(is_blocked_ip(IpAddr::V6(Ipv6Addr::LOCALHOST)));
    assert!(!is_blocked_ip(IpAddr::V4(Ipv4Addr::new(8, 8, 8, 8))));

    let resolved = vec![IpAddr::V4(Ipv4Addr::new(10, 1, 2, 3))];
    assert!(matches!(
        validate_resolved_ips("internal.example", &resolved, HostPolicy::Standard),
        Err(McpHubError::SsrfBlocked { .. })
    ));
    assert!(validate_resolved_ips("internal.example", &resolved, HostPolicy::TrustedLocal).is_ok());
    assert!(validate_resolved_ips("nowhere.example", &[], HostPolicy::Standard).is_err());

    let (host, port) = ssrf::parse_endpoint("https://mcp.chess.com:8443/mcp").unwrap();
    assert_eq!((host.as_str(), port), ("mcp.chess.com", 8443));
    assert!(ssrf::parse_endpoint("ftp://x").is_err());
    assert!(ssrf::parse_endpoint("not a url").is_err());

    assert!(redirect_policy_decision(
        "mcp.chess.com",
        "mcp.chess.com",
        HostPolicy::Standard
    ));
    assert!(!redirect_policy_decision(
        "mcp.chess.com",
        "evil.example",
        HostPolicy::Standard
    ));
    assert!(!redirect_policy_decision(
        "mcp.chess.com",
        "127.0.0.1",
        HostPolicy::Standard
    ));
}

#[test]
fn pending_approval_maps_to_existing_mcp_approval_coach_card() {
    let pending = PendingApproval {
        id: Uuid::nil(),
        server: "chess".to_owned(),
        tool: "log_game".to_owned(),
        arguments: json!({"result": "win"}),
    };
    assert_eq!(
        pending.to_card(),
        CoachCard::McpApproval {
            server: "chess".to_owned(),
            tool: "log_game".to_owned(),
            arguments: json!({"result": "win"}),
            read_only: false,
            approval_id: Some(Uuid::nil()),
            expires: None,
            status: Some("pending".to_owned()),
        }
    );
    assert_eq!(ApprovalStatus::Pending.as_str(), "pending");
    assert_eq!(
        ApprovalStatus::parse("denied"),
        Some(ApprovalStatus::Denied)
    );
    assert_eq!(ApprovalStatus::parse("bogus"), None);
    assert_eq!(McpHubError::MacOffline.code(), "mcp_mac_offline");
}

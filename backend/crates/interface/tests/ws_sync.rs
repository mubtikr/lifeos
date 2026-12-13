//! TASK-003 AC2 proof: two WebSocket clients under one `user_id` relay a
//! laser.sync envelope in under 200ms while a different `user_id` receives none.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

mod common;

use std::time::{Duration, Instant};

use common::{harness_with_ttl, login, register};
use futures_util::{SinkExt, StreamExt};
use serde_json::json;
use tokio_tungstenite::tungstenite::client::IntoClientRequest;
use tokio_tungstenite::tungstenite::Message;

async fn connect(
    addr: std::net::SocketAddr,
    token: &str,
) -> tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>> {
    let mut request = format!("ws://{addr}/api/v1/ws")
        .into_client_request()
        .unwrap();
    request
        .headers_mut()
        .insert("authorization", format!("Bearer {token}").parse().unwrap());
    let (stream, _) = tokio_tungstenite::connect_async(request).await.unwrap();
    stream
}

#[tokio::test]
async fn ws_room_broadcast_is_user_scoped_and_under_200ms() {
    let h = harness_with_ttl(900).await;
    let app = h.app.clone();

    // Same user, two sessions (iPhone + Mac); a second user for isolation.
    let first = register(&h.app, "ws-one@example.com").await;
    let second = login(&h.app, "ws-one@example.com").await;
    let foreign = register(&h.app, "ws-other@example.com").await;
    let peer_token = first["access_token"].as_str().unwrap().to_owned();
    let sender_token = second["access_token"].as_str().unwrap().to_owned();
    let foreign_token = foreign["access_token"].as_str().unwrap().to_owned();

    let listener = tokio::net::TcpListener::bind(("127.0.0.1", 0))
        .await
        .unwrap();
    let addr = listener.local_addr().unwrap();
    tokio::spawn(async move {
        axum::serve(listener, app).await.unwrap();
    });

    let mut peer = connect(addr, &peer_token).await;
    let mut sender = connect(addr, &sender_token).await;
    let mut other = connect(addr, &foreign_token).await;

    // "one broadcasts a laser.sync event" — over the socket, inside its room.
    let started = Instant::now();
    sender
        .send(Message::Text(
            json!({"type": "laser.sync", "payload": {"remaining_secs": 42}})
                .to_string()
                .into(),
        ))
        .await
        .unwrap();

    let received = tokio::time::timeout(Duration::from_millis(200), peer.next())
        .await
        .expect("peer must receive the envelope within 200ms")
        .unwrap()
        .unwrap();
    let elapsed = started.elapsed();
    assert!(elapsed < Duration::from_millis(200), "took {elapsed:?}");
    let text = match received {
        Message::Text(text) => text.to_string(),
        other => panic!("expected a text envelope, got {other:?}"),
    };
    let envelope: serde_json::Value = serde_json::from_str(&text).unwrap();
    assert_eq!(envelope["type"], "laser.sync");
    assert_eq!(envelope["payload"]["remaining_secs"], 42);

    // A different user_id receives nothing.
    let foreign_message = tokio::time::timeout(Duration::from_millis(300), other.next()).await;
    assert!(
        foreign_message.is_err(),
        "a different user must not receive the envelope"
    );

    let _ = peer.close(None).await;
    let _ = sender.close(None).await;
    let _ = other.close(None).await;
}

//! Optional authorization against the self-hosted rd-console.
//!
//! Controlled side: before accepting a login, ask the console (`POST /api/authorize`) whether the
//! controller may connect, handing back the short-lived ticket the controller got from the console
//! (`POST /api/ticket`, authenticated with the controller's console login). Off unless the option
//! `console-authorize` is `Y` (refuse when the console is unreachable) or `soft` (allow then).
//! The console pushes that option to devices as a normal settings strategy.

use hbb_common::{
    config::{Config, LocalConfig},
    log,
};
use serde_json::{json, Value};
use std::time::Duration;

pub enum Verdict {
    Allow,
    Deny(String),
}

fn api_base() -> String {
    crate::common::get_api_server(
        Config::get_option("api-server"),
        Config::get_option("custom-rendezvous-server"),
    )
}

fn mode() -> String {
    Config::get_option("console-authorize")
}

pub fn enabled() -> bool {
    matches!(mode().as_str(), "Y" | "soft")
}

/// Controller side: get a ticket for connecting to `target_id`. Returns "" when this device is not
/// signed in to a console, or the console refuses / is unreachable (the target then decides).
/// Blocking, so it runs on its own thread: callers may already be inside a tokio runtime.
pub fn fetch_ticket(target_id: &str) -> String {
    let token = LocalConfig::get_option("access_token");
    let base = api_base();
    if token.is_empty() || base.is_empty() {
        return String::new();
    }
    let url = format!("{}/api/ticket", base);
    let body = json!({ "id": Config::get_id(), "target": target_id }).to_string();
    let header = format!("Authorization: Bearer {}", token);
    let res =
        std::thread::spawn(move || crate::common::post_request_sync(url, body, &header)).join();
    match res {
        Ok(Ok(text)) => serde_json::from_str::<Value>(&text)
            .ok()
            .and_then(|v| {
                v.get("ticket")
                    .and_then(|t| t.as_str())
                    .map(|t| t.to_owned())
            })
            .unwrap_or_default(),
        _ => String::new(),
    }
}

/// Target side: may `controller_id` connect to this device?
pub async fn authorize(controller_id: &str, ticket: &str) -> Verdict {
    let m = mode();
    if m != "Y" && m != "soft" {
        return Verdict::Allow;
    }
    let unreachable = |why: &str| {
        if m == "soft" {
            log::warn!("Console not reachable ({}), allowing (soft mode)", why);
            Verdict::Allow
        } else {
            Verdict::Deny("the console could not be reached".to_owned())
        }
    };
    let base = api_base();
    if base.is_empty() {
        return unreachable("no API server configured");
    }
    let body = json!({ "id": Config::get_id(), "controller": controller_id, "ticket": ticket })
        .to_string();
    let url = format!("{}/api/authorize", base);
    let res = hbb_common::tokio::time::timeout(
        Duration::from_secs(5),
        crate::common::post_request(url, body, ""),
    )
    .await;
    match res {
        Ok(Ok(text)) => match serde_json::from_str::<Value>(&text) {
            Ok(v) if v.get("allowed").and_then(|a| a.as_bool()) == Some(true) => Verdict::Allow,
            Ok(v) => Verdict::Deny(
                v.get("reason")
                    .and_then(|r| r.as_str())
                    .unwrap_or("not allowed")
                    .to_owned(),
            ),
            Err(_) => unreachable("unexpected reply"),
        },
        Ok(Err(e)) => unreachable(&e.to_string()),
        Err(_) => unreachable("timeout"),
    }
}

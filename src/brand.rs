//! Compile-time branding and server defaults for this build.
//!
//! Server, key and API address are read from build-time environment variables
//! (set as GitHub Actions secrets, see the build workflow). A `custom.txt`
//! next to the executable can still override them.
use std::collections::HashMap;

pub const APP_NAME: &str = "RAK REMOTE SERVER";
const SERVER: Option<&str> = option_env!("RAK_SERVER");
const KEY: Option<&str> = option_env!("RAK_KEY");
const API: Option<&str> = option_env!("RAK_API");

/// Same shape as the signed `custom.txt`, built from this file.
pub fn builtin_config() -> HashMap<String, serde_json::Value> {
    let mut over = serde_json::Map::new();
    let mut put = |k: &str, v: Option<&str>| {
        if let Some(v) = v.map(str::trim).filter(|v| !v.is_empty()) {
            over.insert(k.to_owned(), serde_json::Value::String(v.to_owned()));
        }
    };
    put("custom-rendezvous-server", SERVER);
    put("key", KEY);
    put("api-server", API);
    over.insert(
        "hide-powered-by-me".to_owned(),
        serde_json::Value::String("Y".to_owned()),
    );
    let mut m = HashMap::new();
    m.insert(
        "app-name".to_owned(),
        serde_json::Value::String(APP_NAME.to_owned()),
    );
    m.insert(
        "override-settings".to_owned(),
        serde_json::Value::Object(over),
    );
    m
}

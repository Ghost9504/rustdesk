//! Optional stream-quality reporting to the self-hosted rd-console (controller side).
//!
//! While a session is open the controller already measures frame rate, speed, delay and whether
//! the link is direct or relayed. This module keeps the worst values of each 10 s window and posts
//! them to `POST <api server>/api/stats`, so the console can show "poor stream" next to a session.
//! Nothing is sent when no API server is configured. Set the option `console-stats` to `N` to turn
//! it off.

use hbb_common::{config::Config, log};
use serde_json::json;
use std::{
    collections::HashMap,
    sync::{Mutex, OnceLock},
    time::Duration,
};

const WINDOW: Duration = Duration::from_secs(10);

#[derive(Default, Clone)]
struct Sample {
    direct: Option<bool>,
    stream_type: String,
    codec: String,
    speed: String,
    fps_min: Option<i64>,
    fps_last: Option<i64>,
    delay_max: Option<i64>,
    delay_last: Option<i64>,
    dirty: bool,
}

fn state() -> &'static Mutex<HashMap<String, Sample>> {
    static STATE: OnceLock<Mutex<HashMap<String, Sample>>> = OnceLock::new();
    STATE.get_or_init(|| {
        std::thread::spawn(reporter);
        Mutex::new(HashMap::new())
    })
}

fn enabled() -> bool {
    Config::get_option("console-stats") != "N"
}

fn with<F: FnOnce(&mut Sample)>(target: &str, f: F) {
    if !enabled() {
        return;
    }
    let mut map = state().lock().unwrap();
    let s = map.entry(target.to_owned()).or_default();
    f(s);
    s.dirty = true;
}

pub fn note_connection(target: &str, direct: bool, stream_type: &str) {
    with(target, |s| {
        s.direct = Some(direct);
        s.stream_type = stream_type.to_owned();
    });
}

/// `fps` is frames per second for each remote display; the slowest one is what matters.
pub fn note_quality(target: &str, fps: &HashMap<usize, i32>, speed: &str, codec: Option<String>) {
    let slowest = fps.values().min().map(|v| *v as i64);
    with(target, |s| {
        s.speed = speed.to_owned();
        if let Some(c) = codec {
            s.codec = c;
        }
        if let Some(v) = slowest {
            s.fps_last = Some(v);
            s.fps_min = Some(s.fps_min.map_or(v, |m| m.min(v)));
        }
    });
}

pub fn note_delay(target: &str, delay_ms: i64) {
    with(target, |s| {
        s.delay_last = Some(delay_ms);
        s.delay_max = Some(s.delay_max.map_or(delay_ms, |m| m.max(delay_ms)));
    });
}

/// Session over: send what is left and forget it.
pub fn end(target: &str) {
    let last = state().lock().unwrap().remove(target);
    if let Some(s) = last {
        if s.dirty {
            // called from async code, and the blocking post starts its own runtime: use a thread
            let target = target.to_owned();
            std::thread::spawn(move || post(&target, &s));
        }
    }
}

fn reporter() {
    loop {
        std::thread::sleep(WINDOW);
        let batch: Vec<(String, Sample)> = {
            let mut map = state().lock().unwrap();
            map.iter_mut()
                .filter(|(_, s)| s.dirty)
                .map(|(k, s)| {
                    let out = (k.clone(), s.clone());
                    // start a new window, keep what describes the link itself
                    s.fps_min = None;
                    s.delay_max = None;
                    s.dirty = false;
                    out
                })
                .collect()
        };
        for (target, s) in batch {
            post(&target, &s);
        }
    }
}

fn post(target: &str, s: &Sample) {
    let base = crate::common::get_api_server(
        Config::get_option("api-server"),
        Config::get_option("custom-rendezvous-server"),
    );
    if base.is_empty() {
        return;
    }
    let body = json!({
        "id": Config::get_id(),
        "target": target,
        "direct": s.direct,
        "stream": s.stream_type,
        "codec": s.codec,
        "speed": s.speed,
        "fps": s.fps_last,
        "fps_min": s.fps_min.or(s.fps_last),
        "delay": s.delay_last,
        "delay_max": s.delay_max.or(s.delay_last),
    })
    .to_string();
    let url = format!("{}/api/stats", base);
    if let Err(e) = crate::common::post_request_sync(url, body, "") {
        log::debug!("console stats not sent: {}", e);
    }
}

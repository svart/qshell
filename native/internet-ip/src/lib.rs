use std::ffi::{c_char, CString};

use internet_ip_checker::{Config, country_flag, lookup};
use serde_json::{json, Value};

fn check() -> Value {
    let Ok(config) = Config::load(None) else {
        return json!({ "error": "Could not read the Internet IP checker configuration." });
    };

    let report = lookup::race(&config.servers, config.timeout, false);
    let Some((attempt, ip)) = report.found() else {
        return json!({ "error": "No server returned a public IPv4 address." });
    };

    let phases = attempt.timings.phases();
    let milliseconds = |phase: Option<std::time::Duration>| phase.map(|d| d.as_secs_f64() * 1000.0);
    json!({
        "ip": ip.to_string(),
        "flag": country_flag(ip).ok().flatten().unwrap_or_default(),
        "server": attempt.server,
        "dns": milliseconds(phases.dns),
        "tcp": milliseconds(phases.tcp),
        "tls": milliseconds(phases.tls),
        "http": milliseconds(phases.http),
        "total": milliseconds(phases.total),
    })
}

#[unsafe(no_mangle)]
pub extern "C" fn qshell_internet_ip_check() -> *mut c_char {
    let result = std::panic::catch_unwind(|| check().to_string())
        .unwrap_or_else(|_| r#"{"error":"Internet IP check failed."}"#.to_owned());
    CString::new(result).expect("JSON escapes NUL characters").into_raw()
}

/// # Safety
/// The pointer must come from qshell_internet_ip_check and be freed only once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn qshell_internet_ip_free(result: *mut c_char) {
    drop(unsafe { CString::from_raw(result) });
}

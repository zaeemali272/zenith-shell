use std::io::{self, BufRead, Write};

use crate::{audio_devices, audio_streams, battery, bluetooth, clip_paste, desktop_apps, json_escape, sysmon, wifi};

/// Persistent stdin/stdout line-framed multiplexer.
/// Request:  `<id>\t<command>[ <arg>...]`
/// Response: `<id>\t<single-line-json>`
/// Exits cleanly on stdin EOF.
pub fn run() {
    let stdin = io::stdin();
    let stdout = io::stdout();
    let mut out = io::BufWriter::new(stdout.lock());

    for line_res in stdin.lock().lines() {
        let Ok(line) = line_res else { break };
        let trimmed = line.trim_end_matches(&['\r', '\n'][..]);
        if trimmed.is_empty() {
            continue;
        }

        let (id, req) = match trimmed.split_once('\t') {
            Some((id, req)) => (id.trim(), req.trim()),
            None => ("0", trimmed.trim()),
        };

        let mut parts = req.split_whitespace();
        let cmd = parts.next().unwrap_or("");
        let rest: Vec<&str> = parts.collect();

        let payload = match cmd {
            "ping" => "{\"ok\":true}".to_string(),
            "battery" => battery::run_json(),
            "desktop-apps" => desktop_apps::run_scan_json(),
            "audio-devices" => audio_devices::run_json(),
            "audio-streams" => audio_streams::run_json(),
            "bluetooth" => {
                let do_full = rest.contains(&"--full");
                bluetooth::run_json(do_full)
            }
            "wifi" => match rest.first().copied() {
                Some("status") | Some("fast") => wifi::get_state_json(false, false),
                Some("cached") => wifi::get_state_json(false, true),
                _ => wifi::get_state_json(true, false),
            },
            "sysmon" => {
                let sort_by = rest.first().copied().unwrap_or("cpu");
                sysmon::run_json(sort_by)
            }
            "clip-paste" => {
                let img_dir = req.strip_prefix("clip-paste").map(str::trim).unwrap_or("");
                let raw = clip_paste::run_text(img_dir);
                format!("{{\"output\":\"{}\"}}", json_escape(&raw))
            }
            "quit" | "exit" => {
                let _ = writeln!(out, "{id}\t{{\"ok\":true,\"bye\":true}}");
                let _ = out.flush();
                break;
            }
            other => {
                format!("{{\"error\":\"unknown command\",\"command\":\"{}\"}}", json_escape(other))
            }
        };

        if writeln!(out, "{id}\t{payload}").is_err() || out.flush().is_err() {
            break;
        }
    }
}

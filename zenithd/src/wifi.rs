use std::collections::{HashMap, HashSet};
use std::process::{self, Command};

use crate::json_escape;

struct WifiNet {
    ssid: String,
    signal_pct: i64,
    signal: i64,
    security: String,
    connected: bool,
    is_known: bool,
    password: String,
}

fn split_terse(line: &str) -> Vec<String> {
    let mut fields = Vec::new();
    let mut curr = String::new();
    let mut escaped = false;
    for ch in line.chars() {
        if escaped {
            curr.push(ch);
            escaped = false;
        } else if ch == '\\' {
            escaped = true;
        } else if ch == ':' {
            fields.push(std::mem::take(&mut curr));
        } else {
            curr.push(ch);
        }
    }
    fields.push(curr);
    fields
}

fn run_cmd(args: &[&str]) -> String {
    Command::new("nmcli")
        .args(args)
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn get_wifi_state(do_scan: bool, list_cached: bool) -> String {
    let radio = run_cmd(&["radio", "wifi"]);
    let is_airplane = radio.eq_ignore_ascii_case("disabled");

    let mut known_networks = Vec::new();
    let mut known_set = HashSet::new();
    for line in run_cmd(&["-t", "-f", "NAME,TYPE", "connection", "show"]).lines() {
        if line.is_empty() {
            continue;
        }
        let parts = split_terse(line);
        if parts.len() >= 2 && (parts[1].contains("wireless") || parts[1].contains("wifi")) {
            let name = parts[0].trim().to_string();
            if !name.is_empty() && known_set.insert(name.clone()) {
                known_networks.push(name);
            }
        }
    }

    let mut wifi_dev = String::new();
    let mut current_state = "disconnected".to_string();
    let mut current_ssid = String::new();
    for line in run_cmd(&["-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "dev"]).lines() {
        if line.is_empty() {
            continue;
        }
        let parts = split_terse(line);
        if parts.len() >= 2 && parts[1] == "wifi" {
            wifi_dev = parts[0].trim().to_string();
            let st = parts.get(2).map(|s| s.to_lowercase()).unwrap_or_default();
            let st = st.trim();
            if st == "connected" || st.starts_with("connected ") {
                current_state = "connected".to_string();
            } else if st.contains("connecting") || st.contains("associating") {
                current_state = "connecting".to_string();
            } else {
                current_state = "disconnected".to_string();
            }
            if current_state == "connected" {
                current_ssid = parts.get(3).map(|s| s.trim().to_string()).unwrap_or_default();
            }
            break;
        }
    }

    let mut ipv4_address = String::new();
    if !wifi_dev.is_empty() && current_state == "connected" {
        for line in run_cmd(&["-t", "-f", "IP4.ADDRESS", "dev", "show", &wifi_dev]).lines() {
            if let Some((_, val)) = line.split_once(':') {
                let v = val.trim();
                if !v.is_empty() {
                    ipv4_address = v.to_string();
                    break;
                }
            }
        }
    }

    let mut networks: Vec<WifiNet> = Vec::new();
    if do_scan || list_cached {
        let rescan = if do_scan { "yes" } else { "no" };
        let mut seen = HashSet::new();
        for line in run_cmd(&[
            "-t",
            "-f",
            "SSID,SIGNAL,SECURITY,IN-USE",
            "dev",
            "wifi",
            "list",
            "--rescan",
            rescan,
        ])
        .lines()
        {
            if line.is_empty() {
                continue;
            }
            let parts = split_terse(line);
            if parts.len() >= 4 {
                let ssid = parts[0].trim().to_string();
                if ssid.is_empty() || !seen.insert(ssid.clone()) {
                    continue;
                }
                let signal_pct = parts[1].trim().parse::<i64>().unwrap_or(0);
                let signal = if signal_pct >= 75 {
                    4
                } else if signal_pct >= 50 {
                    3
                } else if signal_pct >= 25 {
                    2
                } else if signal_pct > 0 {
                    1
                } else {
                    0
                };
                let security = parts[2].trim().to_lowercase();
                let is_nm_active = parts[3].trim() == "*";
                let is_active = if current_state == "connected" {
                    if !current_ssid.is_empty() {
                        ssid == current_ssid
                    } else {
                        is_nm_active
                    }
                } else {
                    false
                };
                let is_known = known_set.contains(&ssid);
                if is_active && current_ssid.is_empty() {
                    current_ssid = ssid.clone();
                    current_state = "connected".to_string();
                }
                networks.push(WifiNet {
                    ssid,
                    signal_pct,
                    signal,
                    security,
                    connected: is_active,
                    is_known,
                    password: String::new(),
                });
            }
        }

        if current_state == "connected"
            && !current_ssid.is_empty()
            && !networks.iter().any(|n| n.ssid == current_ssid)
        {
            networks.insert(
                0,
                WifiNet {
                    ssid: current_ssid.clone(),
                    signal_pct: 100,
                    signal: 4,
                    security: String::new(),
                    connected: true,
                    is_known: true,
                    password: String::new(),
                },
            );
        }

        networks.sort_by(|a, b| {
            b.connected
                .cmp(&a.connected)
                .then_with(|| b.is_known.cmp(&a.is_known))
                .then_with(|| b.signal_pct.cmp(&a.signal_pct))
                .then_with(|| a.ssid.to_lowercase().cmp(&b.ssid.to_lowercase()))
        });
    }

    let mut current_password = String::new();
    let mut known_passwords: HashMap<String, String> = HashMap::new();
    if !current_ssid.is_empty() && current_state == "connected" {
        let psk = run_cmd(&[
            "-s",
            "-g",
            "802-11-wireless-security.psk",
            "connection",
            "show",
            &current_ssid,
        ]);
        if !psk.is_empty() {
            current_password = psk.clone();
            known_passwords.insert(current_ssid.clone(), psk);
        }
    }

    for n in &mut networks {
        if n.connected {
            n.password = current_password.clone();
        }
    }

    let known_arr: Vec<String> = known_networks
        .iter()
        .map(|s| format!("\"{}\"", json_escape(s)))
        .collect();
    let known_dict: Vec<String> = known_networks
        .iter()
        .map(|s| format!("\"{}\":true", json_escape(s)))
        .collect();
    let known_pw: Vec<String> = known_passwords
        .iter()
        .map(|(k, v)| format!("\"{}\":\"{}\"", json_escape(k), json_escape(v)))
        .collect();
    let nets_arr: Vec<String> = networks
        .iter()
        .map(|n| {
            let pw_field = if n.connected {
                format!(",\"password\":\"{}\"", json_escape(&n.password))
            } else {
                String::new()
            };
            format!(
                "{{\"ssid\":\"{}\",\"signalPct\":{},\"signal\":{},\"security\":\"{}\",\"connected\":{},\"isKnown\":{}{}}}",
                json_escape(&n.ssid),
                n.signal_pct,
                n.signal,
                json_escape(&n.security),
                n.connected,
                n.is_known,
                pw_field
            )
        })
        .collect();

    format!(
        "{{\"isAirplane\":{},\"currentState\":\"{}\",\"currentSsid\":\"{}\",\"currentPassword\":\"{}\",\"ipv4Address\":\"{}\",\"knownNetworks\":[{}],\"knownDict\":{{{}}},\"knownPasswords\":{{{}}},\"networks\":[{}]}}",
        is_airplane,
        json_escape(&current_state),
        json_escape(&current_ssid),
        json_escape(&current_password),
        json_escape(&ipv4_address),
        known_arr.join(","),
        known_dict.join(","),
        known_pw.join(","),
        nets_arr.join(","),
    )
}

pub fn get_state_json(do_scan: bool, list_cached: bool) -> String {
    get_wifi_state(do_scan, list_cached)
}

pub fn run(args: &[String]) {
    let mut do_scan = true;
    let mut list_cached = false;

    if let Some(cmd) = args.first().map(|s| s.to_lowercase()) {
        match cmd.as_str() {
            "status" | "fast" => do_scan = false,
            "cached" => {
                do_scan = false;
                list_cached = true;
            }
            "connect" if args.len() >= 2 => {
                let ssid = &args[1];
                let password = args.get(2).map(String::as_str).unwrap_or("");
                let out = if !password.is_empty() {
                    let _ = Command::new("nmcli")
                        .args(["connection", "delete", "id", ssid])
                        .output();
                    Command::new("nmcli")
                        .args(["dev", "wifi", "connect", ssid, "password", password])
                        .output()
                } else {
                    Command::new("nmcli")
                        .args(["dev", "wifi", "connect", ssid])
                        .output()
                };
                match out {
                    Ok(res) => {
                        let s = String::from_utf8_lossy(&res.stdout);
                        let e = String::from_utf8_lossy(&res.stderr);
                        let msg = if !s.trim().is_empty() { s.trim() } else { e.trim() };
                        if !msg.is_empty() {
                            println!("{msg}");
                        }
                        process::exit(res.status.code().unwrap_or(1));
                    }
                    Err(_) => process::exit(1),
                }
            }
            "disconnect" => {
                for line in run_cmd(&["-t", "-f", "DEVICE,TYPE", "dev"]).lines() {
                    let parts = split_terse(line);
                    if parts.len() >= 2 && parts[1] == "wifi" {
                        let dev = parts[0].trim();
                        if !dev.is_empty() {
                            println!("{}", run_cmd(&["dev", "disconnect", dev]));
                        }
                        break;
                    }
                }
                return;
            }
            "forget" if args.len() >= 2 => {
                println!("{}", run_cmd(&["connection", "delete", &args[1]]));
                return;
            }
            "airplane" => {
                let enable = args.get(1).map(|s| s.to_lowercase()).unwrap_or_else(|| "off".to_string());
                let state = if matches!(enable.as_str(), "true" | "on" | "1" | "yes") {
                    "off"
                } else {
                    "on"
                };
                println!("{}", run_cmd(&["radio", "wifi", state]));
                return;
            }
            "get_password" if args.len() >= 2 => {
                println!(
                    "{}",
                    run_cmd(&[
                        "-s",
                        "-g",
                        "802-11-wireless-security.psk",
                        "connection",
                        "show",
                        &args[1],
                    ])
                );
                return;
            }
            _ => {}
        }
    }

    println!("{}", get_wifi_state(do_scan, list_cached));
}

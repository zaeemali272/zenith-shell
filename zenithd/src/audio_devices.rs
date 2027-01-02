use std::collections::HashMap;
use std::process::Command;
use std::thread;
use std::time::Duration;

use crate::json_escape;

#[derive(Clone)]
struct AudioItem {
    id: i64,
    name: String,
    is_default: bool,
}

fn run_cmd(prog: &str, args: &[&str]) -> String {
    Command::new(prog)
        .args(args)
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .unwrap_or_default()
}

fn get_desc(dev_id: i64) -> String {
    let id_str = dev_id.to_string();
    let out = run_cmd("wpctl", &["inspect", &id_str]);
    for line in out.lines() {
        if line.contains("node.description") {
            if let Some((_, rest)) = line.split_once('=') {
                let trimmed = rest.trim();
                if let Some(stripped) = trimmed.strip_prefix('"').and_then(|s| s.strip_suffix('"')) {
                    return stripped.to_string();
                }
            }
        }
    }
    String::new()
}

fn parse_numbered_line(line: &str) -> Option<(bool, i64, String)> {
    // Strip leading tree-drawing characters and spaces
    let cleaned = line
        .trim_start_matches(|c: char| !c.is_ascii_digit() && c != '*')
        .trim_start();
    let (is_def, rest) = if let Some(after) = cleaned.strip_prefix('*') {
        (true, after.trim_start())
    } else {
        (false, cleaned)
    };
    let dot_pos = rest.find('.')?;
    let id_str = rest[..dot_pos].trim();
    if id_str.is_empty() || !id_str.chars().all(|c| c.is_ascii_digit()) {
        return None;
    }
    let id = id_str.parse::<i64>().ok()?;
    let after_dot = rest[dot_pos + 1..].trim_start();
    let name_part = match after_dot.find('[') {
        Some(idx) => after_dot[..idx].trim(),
        None => after_dot.trim(),
    };
    Some((is_def, id, name_part.to_string()))
}

fn activate_bluez_profile(dev_id: i64) -> bool {
    let id_str = dev_id.to_string();
    let raw = run_cmd("pw-dump", &[&id_str]);
    if raw.is_empty() {
        return false;
    }
    // Lightweight scan of EnumProfile objects in pw-dump output
    let Some(enum_pos) = raw.find("\"EnumProfile\"") else {
        return false;
    };
    let section = &raw[enum_pos..];
    let mut best_priority: i64 = i64::MIN;
    let mut best_index: Option<i64> = None;

    for chunk in section.split('{').skip(1) {
        if let Some(end) = chunk.find('}') {
            let obj = &chunk[..end];
            if !obj.contains("\"index\"") || !obj.contains("\"name\"") {
                continue;
            }
            if obj.contains("\"available\": \"no\"") || obj.contains("\"available\":\"no\"") {
                continue;
            }
            let is_a2dp = obj.contains("a2dp-sink");
            let is_sink = obj.contains("Audio/Sink");
            if !is_a2dp && !is_sink {
                continue;
            }
            let idx = extract_json_int(obj, "\"index\"");
            let prio = extract_json_int(obj, "\"priority\"").unwrap_or(0)
                + if is_a2dp { 1_000_000 } else { 0 };
            if let Some(i) = idx {
                if prio > best_priority {
                    best_priority = prio;
                    best_index = Some(i);
                }
            }
        }
    }

    if let Some(idx) = best_index {
        let idx_str = idx.to_string();
        let _ = Command::new("wpctl")
            .args(["set-profile", &id_str, &idx_str])
            .status();
        return true;
    }
    false
}

fn extract_json_int(s: &str, key: &str) -> Option<i64> {
    let pos = s.find(key)?;
    let after = s[pos + key.len()..].trim_start();
    let after_colon = after.strip_prefix(':')?.trim_start();
    let num_len = after_colon
        .bytes()
        .take_while(|b| b.is_ascii_digit() || *b == b'-')
        .count();
    if num_len == 0 {
        return None;
    }
    after_colon[..num_len].parse::<i64>().ok()
}

fn get_devices(auto_fix: bool) -> (Vec<AudioItem>, Vec<AudioItem>, i64, i64) {
    let out = run_cmd("wpctl", &["status"]);
    let mut sinks: Vec<AudioItem> = Vec::new();
    let mut sources: Vec<AudioItem> = Vec::new();
    let mut active_sink: i64 = -1;
    let mut active_source: i64 = -1;

    let mut in_audio = false;
    let mut in_devices = false;
    let mut in_sinks = false;
    let mut in_sources = false;
    let mut bluez_devices: HashMap<i64, String> = HashMap::new();

    for line in out.lines() {
        let trimmed = line.trim();
        if trimmed.starts_with("Audio") {
            in_audio = true;
            continue;
        } else if trimmed.starts_with("Video") || trimmed.starts_with("Settings") {
            in_audio = false;
            in_devices = false;
            in_sinks = false;
            in_sources = false;
            continue;
        }
        if !in_audio {
            continue;
        }

        if line.contains("Devices:") {
            in_devices = true;
            in_sinks = false;
            in_sources = false;
            continue;
        } else if line.contains("Sinks:") {
            in_sinks = true;
            in_devices = false;
            in_sources = false;
            continue;
        } else if line.contains("Sources:") {
            in_sources = true;
            in_devices = false;
            in_sinks = false;
            continue;
        } else if line.contains("Filters:") || line.contains("Streams:") {
            in_devices = false;
            in_sinks = false;
            in_sources = false;
        }

        if in_devices {
            if line.contains("[bluez5]") {
                if let Some((_, id, name)) = parse_numbered_line(line) {
                    bluez_devices.insert(id, name);
                }
            }
            continue;
        }

        if in_sinks || in_sources {
            if let Some((is_def, dev_id, mut dev_name)) = parse_numbered_line(line) {
                if dev_name.is_empty()
                    || dev_name == "(null)"
                    || dev_name.to_lowercase().contains("camera")
                {
                    continue;
                }
                if dev_name.starts_with("Built-in Audio") {
                    dev_name = if in_sources {
                        "Built-in Microphone".to_string()
                    } else {
                        "Built-in Speaker".to_string()
                    };
                } else if dev_name.starts_with("bluez_") {
                    let desc = get_desc(dev_id);
                    if !desc.is_empty() {
                        dev_name = desc;
                    }
                }
                let item = AudioItem {
                    id: dev_id,
                    name: dev_name,
                    is_default: is_def,
                };
                if in_sinks {
                    if is_def {
                        active_sink = dev_id;
                    }
                    sinks.push(item);
                } else {
                    if is_def {
                        active_source = dev_id;
                    }
                    sources.push(item);
                }
            }
        }
    }

    if auto_fix && !bluez_devices.is_empty() {
        let mut fixed_any = false;
        for (b_id, b_name) in &bluez_devices {
            let b_low = b_name.to_lowercase();
            let found = sinks.iter().any(|s| {
                let s_low = s.name.to_lowercase();
                s_low.contains(&b_low) || s_low.contains("bluez") || s_low.contains("bluetooth")
            });
            if !found && activate_bluez_profile(*b_id) {
                fixed_any = true;
            }
        }
        if fixed_any {
            thread::sleep(Duration::from_millis(150));
            return get_devices(false);
        }
    }

    let bluez_names_low: Vec<String> = bluez_devices.values().map(|s| s.to_lowercase()).collect();
    let has_bluez = |list: &[AudioItem]| {
        list.iter().any(|s| {
            let l = s.name.to_lowercase();
            l.contains("bluez")
                || l.contains("bluetooth")
                || bluez_names_low.iter().any(|b| l.contains(b))
        })
    };

    if !bluez_devices.is_empty() && !has_bluez(&sinks) {
        for line in out.lines() {
            let l = line.to_lowercase();
            if line.contains("[Audio/Sink]")
                && (l.contains("bluez")
                    || l.contains("bluetooth")
                    || bluez_names_low.iter().any(|b| l.contains(b)))
            {
                if let Some((is_def, dev_id, _)) = parse_numbered_line(line) {
                    let desc = get_desc(dev_id);
                    let name = if desc.is_empty() {
                        "Bluetooth Headset".to_string()
                    } else {
                        desc
                    };
                    if is_def {
                        active_sink = dev_id;
                    }
                    sinks.push(AudioItem {
                        id: dev_id,
                        name,
                        is_default: is_def,
                    });
                }
            }
        }
    }

    if !bluez_devices.is_empty() && !has_bluez(&sources) {
        for line in out.lines() {
            let l = line.to_lowercase();
            if line.contains("[Audio/Source]")
                && (l.contains("bluez")
                    || l.contains("bluetooth")
                    || bluez_names_low.iter().any(|b| l.contains(b)))
            {
                if let Some((is_def, dev_id, _)) = parse_numbered_line(line) {
                    let desc = get_desc(dev_id);
                    let name = if desc.is_empty() {
                        "Bluetooth Microphone".to_string()
                    } else {
                        desc
                    };
                    if is_def {
                        active_source = dev_id;
                    }
                    sources.push(AudioItem {
                        id: dev_id,
                        name,
                        is_default: is_def,
                    });
                }
            }
        }
    }

    (sinks, sources, active_sink, active_source)
}

fn format_items(items: &[AudioItem]) -> String {
    let mut out = String::from("[");
    for (i, item) in items.iter().enumerate() {
        if i > 0 {
            out.push(',');
        }
        out.push_str(&format!(
            "{{\"id\":{},\"name\":\"{}\",\"isDefault\":{}}}",
            item.id,
            json_escape(&item.name),
            item.is_default
        ));
    }
    out.push(']');
    out
}

pub fn run_json() -> String {
    let (sinks, sources, active_sink, active_source) = get_devices(true);
    format!(
        "{{\"sinks\":{},\"sources\":{},\"activeSinkId\":{},\"activeSourceId\":{}}}",
        format_items(&sinks),
        format_items(&sources),
        active_sink,
        active_source
    )
}

pub fn run() {
    println!("{}", run_json());
}

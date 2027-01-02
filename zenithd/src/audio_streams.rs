use std::process::Command;

use crate::json_escape;

fn extract_str_prop(block: &str, key: &str) -> Option<String> {
    let needle = format!("\"{key}\"");
    let pos = block.find(&needle)?;
    let after = block[pos + needle.len()..].trim_start().strip_prefix(':')?.trim_start();
    let rest = after.strip_prefix('"')?;
    let mut out = String::new();
    let mut esc = false;
    for ch in rest.chars() {
        if esc {
            out.push(ch);
            esc = false;
        } else if ch == '\\' {
            esc = true;
        } else if ch == '"' {
            return Some(out);
        } else {
            out.push(ch);
        }
    }
    None
}

fn extract_bool_prop(block: &str, key: &str) -> Option<bool> {
    let needle = format!("\"{key}\"");
    let pos = block.find(&needle)?;
    let after = block[pos + needle.len()..].trim_start().strip_prefix(':')?.trim_start();
    if after.starts_with("true") {
        Some(true)
    } else if after.starts_with("false") {
        Some(false)
    } else {
        None
    }
}

fn extract_i64_prop(block: &str, key: &str) -> Option<i64> {
    let needle = format!("\"{key}\"");
    let pos = block.find(&needle)?;
    let after = block[pos + needle.len()..].trim_start().strip_prefix(':')?.trim_start();
    let len = after
        .bytes()
        .take_while(|b| b.is_ascii_digit() || *b == b'-')
        .count();
    if len == 0 {
        return None;
    }
    after[..len].parse::<i64>().ok()
}

fn extract_max_channel_volume_pct(block: &str) -> Option<i64> {
    let pos = block.find("\"channelVolumes\"")?;
    let after = block[pos + "\"channelVolumes\"".len()..].trim_start().strip_prefix(':')?.trim_start();
    let arr_start = after.strip_prefix('[')?;
    let arr_end = arr_start.find(']')?;
    let max_vol = arr_start[..arr_end]
        .split(',')
        .filter_map(|v| v.trim().parse::<f64>().ok())
        .fold(0.0_f64, f64::max);
    Some((max_vol.max(0.0).cbrt() * 100.0).round() as i64)
}

pub fn run_json() -> String {
    let Ok(out) = Command::new("pw-dump").output() else {
        return "[]".to_string();
    };
    let Ok(raw) = String::from_utf8(out.stdout) else {
        return "[]".to_string();
    };

    // Split top-level objects cleanly by brace depth
    let mut results = Vec::new();
    let bytes = raw.as_bytes();
    let mut depth: i32 = 0;
    let mut in_str = false;
    let mut esc = false;
    let mut obj_start: Option<usize> = None;

    for (i, &b) in bytes.iter().enumerate() {
        if in_str {
            if esc {
                esc = false;
            } else if b == b'\\' {
                esc = true;
            } else if b == b'"' {
                in_str = false;
            }
            continue;
        }
        match b {
            b'"' => in_str = true,
            b'{' => {
                if depth == 1 {
                    obj_start = Some(i);
                }
                depth += 1;
            }
            b'}' => {
                depth -= 1;
                if depth == 1 {
                    if let Some(start) = obj_start.take() {
                        let obj = &raw[start..=i];
                        if obj.contains("\"PipeWire:Interface:Node\"")
                            && obj.contains("\"Stream/Output/Audio\"")
                        {
                            if let Some(id) = extract_i64_prop(obj, "id") {
                                let name = extract_str_prop(obj, "application.name")
                                    .or_else(|| extract_str_prop(obj, "media.name"))
                                    .unwrap_or_else(|| "App".to_string());
                                let vol_pct = extract_max_channel_volume_pct(obj).unwrap_or(100);
                                let muted = extract_bool_prop(obj, "mute").unwrap_or(false);
                                results.push(format!(
                                    "{{\"index\":{},\"properties\":{{\"application.name\":\"{}\"}},\"volume\":{{\"front-left\":{{\"value_percent\":\"{}%\"}}}},\"mute\":{}}}",
                                    id,
                                    json_escape(&name),
                                    vol_pct,
                                    muted
                                ));
                            }
                        }
                    }
                }
            }
            b'[' if depth == 0 => depth = 1,
            b']' if depth == 1 => depth = 0,
            _ => {}
        }
    }

    format!("[{}]", results.join(","))
}

pub fn run() {
    println!("{}", run_json());
}

use std::fs;
use std::path::Path;

use crate::json_escape;

fn read_trimmed(path: &Path) -> String {
    fs::read_to_string(path)
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn read_i64_first(dir: &Path, names: &[&str], default: i64) -> i64 {
    for name in names {
        let p = dir.join(name);
        if let Ok(s) = fs::read_to_string(&p) {
            if let Ok(v) = s.trim().parse::<i64>() {
                return v;
            }
        }
    }
    default
}

pub fn run() {
    println!("{}", run_json());
}

pub fn run_json() -> String {
    let ps_dir = Path::new("/sys/class/power_supply");
    let mut bat_paths = Vec::new();
    let mut ac_paths = Vec::new();

    if let Ok(rd) = fs::read_dir(ps_dir) {
        for entry in rd.flatten() {
            let name = entry.file_name().to_string_lossy().to_string();
            let path = entry.path();
            if name.starts_with("BAT") && path.is_dir() {
                bat_paths.push(path);
            } else if name.starts_with("AC") || name.starts_with("ADP") || name.starts_with("Mains") {
                ac_paths.push(path);
            }
        }
    }
    bat_paths.sort();
    ac_paths.sort();

    let mut total_now: i64 = 0;
    let mut total_full: i64 = 0;
    let mut total_design: i64 = 0;
    let mut total_rate: i64 = 0;
    let mut total_volt: i64 = 0;
    let mut total_cycles: i64 = 0;
    let mut total_cap: i64 = 0;
    let mut valid_caps: i64 = 0;
    let mut statuses: Vec<String> = Vec::new();

    for b in &bat_paths {
        let cap = read_i64_first(b, &["capacity"], -1);
        let stat_raw = read_trimmed(&b.join("status"));
        let stat = if stat_raw.is_empty() {
            "unknown".to_string()
        } else {
            stat_raw.to_lowercase()
        };
        let cycles = read_i64_first(b, &["cycle_count"], 0);
        let volt = read_i64_first(b, &["voltage_now", "voltage_avg"], 0);
        let rate = read_i64_first(b, &["power_now", "current_now"], 0).abs();
        let now = read_i64_first(b, &["energy_now", "charge_now"], 0);
        let full = read_i64_first(b, &["energy_full", "charge_full"], 0);
        let design = read_i64_first(b, &["energy_full_design", "charge_full_design"], 0);

        if cap >= 0 {
            total_cap += cap;
            valid_caps += 1;
        }
        total_now += now;
        total_full += full;
        total_design += design;
        total_rate += rate;
        total_volt += volt;
        total_cycles += cycles;
        statuses.push(stat);
    }

    let mut ac_online = false;
    for ac in &ac_paths {
        if read_trimmed(&ac.join("online")) == "1" {
            ac_online = true;
            break;
        }
    }
    if statuses.iter().any(|s| s == "charging") {
        ac_online = true;
    }

    let mut temp: f64 = 0.0;
    if let Ok(rd) = fs::read_dir("/sys/class/hwmon") {
        let mut hwmons: Vec<_> = rd.flatten().map(|e| e.path()).collect();
        hwmons.sort();
        for hw in hwmons {
            let s = read_trimmed(&hw.join("temp1_input"));
            if let Ok(v) = s.parse::<f64>() {
                temp = v / 1000.0;
                break;
            }
        }
    }

    let cap_out = if valid_caps > 0 {
        total_cap / valid_caps
    } else {
        -1
    };
    let status_json: Vec<String> = statuses
        .iter()
        .map(|s| format!("\"{}\"", json_escape(s)))
        .collect();

    format!(
        "{{\"acOnline\":{},\"cap\":{},\"now\":{},\"full\":{},\"design\":{},\"rate\":{},\"volt\":{},\"cycles\":{},\"statuses\":[{}],\"temp\":{:.1},\"count\":{}}}",
        ac_online,
        cap_out,
        total_now,
        total_full,
        total_design,
        total_rate,
        total_volt,
        total_cycles,
        status_json.join(","),
        temp,
        bat_paths.len()
    )
}

use std::collections::{HashMap, HashSet};
use std::env;
use std::fs;
use std::path::Path;
use std::process::Command;

use crate::json_escape;

fn read_trimmed(path: &Path) -> String {
    fs::read_to_string(path)
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn read_hostname() -> String {
    let h = read_trimmed(Path::new("/etc/hostname"));
    if !h.is_empty() {
        return h;
    }
    Command::new("hostname")
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| "localhost".to_string())
}

fn read_uname(flag: &str) -> String {
    Command::new("uname")
        .arg(flag)
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn get_system_info_json() -> String {
    let mut os_name = "Linux".to_string();
    for line in read_trimmed(Path::new("/etc/os-release")).lines() {
        if let Some(rest) = line.strip_prefix("PRETTY_NAME=") {
            os_name = rest.trim().trim_matches('"').trim_matches('\'').to_string();
            break;
        }
    }

    let vendor = read_trimmed(Path::new("/sys/devices/virtual/dmi/id/sys_vendor"));
    let product = read_trimmed(Path::new("/sys/devices/virtual/dmi/id/product_name"));
    let is_ignored = |s: &str| {
        matches!(
            s.to_lowercase().as_str(),
            "to be filled by o.e.m."
                | "default string"
                | "system product name"
                | "system manufacturer"
                | "not specified"
                | "none"
                | ""
        )
    };
    let mut parts = Vec::new();
    if !is_ignored(&vendor) {
        parts.push(vendor.clone());
    }
    if !is_ignored(&product) && !product.eq_ignore_ascii_case(&vendor) {
        parts.push(product);
    }
    let device = if parts.is_empty() {
        "Linux Workstation".to_string()
    } else {
        parts.join(" ")
    };

    let mut cpu_model = String::new();
    let mut threads: usize = 0;
    for line in read_trimmed(Path::new("/proc/cpuinfo")).lines() {
        if line.starts_with("processor") {
            threads += 1;
        } else if cpu_model.is_empty() && (line.starts_with("model name") || line.starts_with("Model")) {
            if let Some((_, v)) = line.split_once(':') {
                cpu_model = v.split_whitespace().collect::<Vec<_>>().join(" ");
            }
        }
    }
    if threads == 0 {
        threads = 1;
    }

    let uptime_sec = read_trimmed(Path::new("/proc/uptime"))
        .split_whitespace()
        .next()
        .and_then(|s| s.parse::<f64>().ok())
        .unwrap_or(0.0) as u64;
    let h = uptime_sec / 3600;
    let m = (uptime_sec % 3600) / 60;
    let uptime_str = if h > 0 {
        format!("{h}h {m}m")
    } else {
        format!("{m}m")
    };

    let desktop = env::var("XDG_CURRENT_DESKTOP")
        .or_else(|_| env::var("DESKTOP_SESSION"))
        .unwrap_or_else(|_| "Wayland".to_string());
    let session_type = env::var("XDG_SESSION_TYPE").unwrap_or_else(|_| {
        if env::var("WAYLAND_DISPLAY").is_ok() {
            "Wayland".to_string()
        } else {
            "X11".to_string()
        }
    });
    let mut sess_chars = session_type.chars();
    let sess_cap = match sess_chars.next() {
        Some(c) => format!("{}{}", c.to_uppercase(), sess_chars.as_str()),
        None => String::new(),
    };

    let mut battery_json = "null".to_string();
    if let Ok(rd) = fs::read_dir("/sys/class/power_supply") {
        let mut bats: Vec<_> = rd
            .flatten()
            .filter(|e| e.file_name().to_string_lossy().starts_with("BAT"))
            .map(|e| e.path())
            .collect();
        bats.sort();
        for bat in bats {
            let cap = read_trimmed(&bat.join("capacity"));
            if let Ok(pct) = cap.parse::<i64>() {
                let status = {
                    let s = read_trimmed(&bat.join("status"));
                    if s.is_empty() { "Unknown".to_string() } else { s }
                };
                let p_now = read_trimmed(&bat.join("power_now")).parse::<f64>().ok();
                let c_now = read_trimmed(&bat.join("current_now")).parse::<f64>().ok();
                let v_now = read_trimmed(&bat.join("voltage_now")).parse::<f64>().ok();
                let watts = if let Some(p) = p_now {
                    (p / 1e6 * 10.0).round() / 10.0
                } else if let (Some(c), Some(v)) = (c_now, v_now) {
                    ((c * v) / 1e12 * 10.0).round() / 10.0
                } else {
                    0.0
                };
                let e_full = read_trimmed(&bat.join("energy_full"))
                    .parse::<f64>()
                    .ok()
                    .or_else(|| read_trimmed(&bat.join("charge_full")).parse::<f64>().ok());
                let e_design = read_trimmed(&bat.join("energy_full_design"))
                    .parse::<f64>()
                    .ok()
                    .or_else(|| read_trimmed(&bat.join("charge_full_design")).parse::<f64>().ok());
                let health = match (e_full, e_design) {
                    (Some(f), Some(d)) if d > 0.0 => ((f / d) * 100.0).round().min(100.0) as i64,
                    _ => 0,
                };
                battery_json = format!(
                    "{{\"percent\":{},\"status\":\"{}\",\"watts\":{:.1},\"health\":{}}}",
                    pct,
                    json_escape(&status),
                    watts,
                    health
                );
                break;
            }
        }
    }

    let user = env::var("USER").unwrap_or_else(|_| "user".to_string());
    let hostname = read_hostname();
    let kernel = read_uname("-r");
    let arch = read_uname("-m");

    format!(
        "{{\"user\":\"{}\",\"hostname\":\"{}\",\"os\":\"{}\",\"kernel\":\"{}\",\"arch\":\"{}\",\"device\":\"{}\",\"cpuModel\":\"{}\",\"threads\":{},\"desktop\":\"{} ({})\",\"uptime\":\"{}\",\"battery\":{}}}",
        json_escape(&user),
        json_escape(&hostname),
        json_escape(&os_name),
        json_escape(&kernel),
        json_escape(&arch),
        json_escape(&device),
        json_escape(&cpu_model),
        threads,
        json_escape(&desktop),
        json_escape(&sess_cap),
        json_escape(&uptime_str),
        battery_json,
    )
}

fn detect_gpu_name() -> String {
    if let Ok(out) = Command::new("lspci").output() {
        let s = String::from_utf8_lossy(&out.stdout);
        for line in s.lines() {
            if line.contains("VGA compatible controller")
                || line.contains("3D controller")
                || line.contains("Display controller")
            {
                let mut parts = line.splitn(3, ':');
                let _ = (parts.next(), parts.next());
                if let Some(rest) = parts.next() {
                    let mut name = rest.trim().to_string();
                    if let Some(idx) = name.rfind("(rev ") {
                        name = name[..idx].trim().to_string();
                    }
                    if name.chars().count() > 42 {
                        let truncated: String = name.chars().take(40).collect();
                        name = format!("{truncated}…");
                    }
                    return name;
                }
            }
        }
    }
    "GPU".to_string()
}

fn get_gpu_info_json() -> String {
    if let Ok(out) = Command::new("nvidia-smi")
        .args([
            "--query-gpu=name,utilization.gpu,memory.used,memory.total,temperature.gpu",
            "--format=csv,noheader,nounits",
        ])
        .output()
    {
        if out.status.success() {
            let s = String::from_utf8_lossy(&out.stdout);
            if let Some(first) = s.lines().next() {
                let parts: Vec<&str> = first.split(',').map(|p| p.trim()).collect();
                if parts.len() >= 5 {
                    let util = parts[1].parse::<f64>().unwrap_or(0.0) as i64;
                    let used = parts[2].parse::<f64>().unwrap_or(0.0) as i64;
                    let total = parts[3].parse::<f64>().unwrap_or(0.0) as i64;
                    let temp = parts[4].parse::<f64>().unwrap_or(0.0) as i64;
                    return format!(
                        "{{\"available\":true,\"name\":\"{}\",\"util\":{},\"vramUsedMb\":{},\"vramTotalMb\":{},\"temp\":{}}}",
                        json_escape(parts[0]),
                        util,
                        used,
                        total,
                        temp
                    );
                }
            }
        }
    }

    let gpu_label = detect_gpu_name();
    if let Ok(rd) = fs::read_dir("/sys/class/drm") {
        let mut cards: Vec<_> = rd
            .flatten()
            .filter(|e| {
                let n = e.file_name().to_string_lossy().to_string();
                n.starts_with("card") && !n.contains('-')
            })
            .map(|e| e.path().join("device"))
            .collect();
        cards.sort();
        for card in cards {
            let busy = read_trimmed(&card.join("gpu_busy_percent"));
            if !busy.is_empty() {
                let util = busy.parse::<f64>().unwrap_or(0.0) as i64;
                let vram_u = read_trimmed(&card.join("mem_info_vram_used"))
                    .parse::<u64>()
                    .unwrap_or(0)
                    / (1024 * 1024);
                let vram_t = read_trimmed(&card.join("mem_info_vram_total"))
                    .parse::<u64>()
                    .unwrap_or(0)
                    / (1024 * 1024);
                let vram_pct = if vram_t > 0 {
                    ((vram_u as f64 / vram_t as f64) * 100.0).round() as i64
                } else {
                    0
                };
                let mut temp = 0_i64;
                if let Ok(hw) = fs::read_dir(card.join("hwmon")) {
                    for h in hw.flatten() {
                        let t = read_trimmed(&h.path().join("temp1_input"));
                        if let Ok(v) = t.parse::<i64>() {
                            temp = v / 1000;
                            break;
                        }
                    }
                }
                return format!(
                    "{{\"available\":true,\"name\":\"{}\",\"util\":{},\"vramUsedMb\":{},\"vramTotalMb\":{},\"vramPercent\":{},\"freq\":\"\",\"temp\":{}}}",
                    json_escape(&gpu_label),
                    util,
                    vram_u,
                    vram_t,
                    vram_pct,
                    temp
                );
            }
        }
    }

    format!(
        "{{\"available\":false,\"name\":\"{}\",\"util\":0,\"vramUsedMb\":0,\"vramTotalMb\":0,\"vramPercent\":0,\"freq\":\"\",\"temp\":0}}",
        json_escape(&gpu_label)
    )
}

fn get_mem_info_json() -> String {
    let mut map: HashMap<String, u64> = HashMap::new();
    for line in read_trimmed(Path::new("/proc/meminfo")).lines() {
        if let Some((k, rest)) = line.split_once(':') {
            if let Some(val) = rest.split_whitespace().next().and_then(|v| v.parse::<u64>().ok()) {
                map.insert(k.trim().to_string(), val);
            }
        }
    }
    let total_kb = *map.get("MemTotal").unwrap_or(&0);
    let avail_kb = *map.get("MemAvailable").or_else(|| map.get("MemFree")).unwrap_or(&0);
    let used_kb = total_kb.saturating_sub(avail_kb);
    let swap_total = *map.get("SwapTotal").unwrap_or(&0);
    let swap_free = *map.get("SwapFree").unwrap_or(&0);
    let swap_used = swap_total.saturating_sub(swap_free);
    let pct = if total_kb > 0 {
        ((used_kb as f64 / total_kb as f64) * 100.0).round() as u64
    } else {
        0
    };
    let swap_pct = if swap_total > 0 {
        ((swap_used as f64 / swap_total as f64) * 100.0).round() as u64
    } else {
        0
    };
    format!(
        "{{\"usedGb\":{:.2},\"totalGb\":{:.2},\"percent\":{},\"swapUsedGb\":{:.2},\"swapTotalGb\":{:.2},\"swapPercent\":{}}}",
        used_kb as f64 / (1024.0 * 1024.0),
        total_kb as f64 / (1024.0 * 1024.0),
        pct,
        swap_used as f64 / (1024.0 * 1024.0),
        swap_total as f64 / (1024.0 * 1024.0),
        swap_pct
    )
}

fn get_disks_json() -> String {
    let mut disks = Vec::new();
    let mut seen = HashSet::new();
    if let Ok(out) = Command::new("df")
        .args(["-B1", "-x", "tmpfs", "-x", "devtmpfs", "-x", "squashfs", "-x", "overlay"])
        .output()
    {
        let s = String::from_utf8_lossy(&out.stdout);
        for line in s.lines().skip(1) {
            let parts: Vec<&str> = line.split_whitespace().collect();
            if parts.len() < 6 {
                continue;
            }
            let (dev, total_b, used_b, pct_s, mount) = (parts[0], parts[1], parts[2], parts[4], parts[5]);
            if !dev.starts_with("/dev/") || !seen.insert(dev.to_string()) {
                continue;
            }
            if mount.starts_with("/nix/store") || mount.starts_with("/boot") {
                continue;
            }
            let total_gb = total_b.parse::<f64>().unwrap_or(0.0) / (1024.0 * 1024.0 * 1024.0);
            let used_gb = used_b.parse::<f64>().unwrap_or(0.0) / (1024.0 * 1024.0 * 1024.0);
            let pct = pct_s.trim_end_matches('%').parse::<i64>().unwrap_or(0);
            let dev_name = Path::new(dev)
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or(dev);
            disks.push(format!(
                "{{\"mount\":\"{}\",\"dev\":\"{}\",\"usedGb\":{:.1},\"totalGb\":{:.1},\"percent\":{}}}",
                json_escape(mount),
                json_escape(dev_name),
                used_gb,
                total_gb,
                pct
            ));
            if disks.len() >= 4 {
                break;
            }
        }
    }
    format!("[{}]", disks.join(","))
}

fn normalize_pkg(comm: &str) -> (String, String, String) {
    let clean = comm.trim_start_matches('.').trim();
    let mut low = clean.to_lowercase();
    for suf in ["-wrapped", "-wrapper", "-wra"] {
        if let Some(stripped) = low.strip_suffix(suf) {
            low = stripped.to_string();
            break;
        }
    }
    let low = low.trim().to_string();

    if low.starts_with("kworker")
        || low.starts_with("ksoftirqd")
        || low.starts_with("kswapd")
        || low.starts_with("rcu")
        || low.starts_with("migration")
        || low.starts_with("watchdog")
        || low.starts_with("irq/")
    {
        return ("linux-kernel".into(), "Linux Kernel".into(), "system-run".into());
    }
    if matches!(low.as_str(), "brave" | "brave-origin" | "chrome_crashpad_handler" | "chrome_crashpad")
        || low.starts_with("brave")
    {
        return ("brave-browser".into(), "Brave".into(), "brave-browser".into());
    }
    if low.starts_with("zen") {
        return ("zen".into(), "Zen Browser".into(), "zen".into());
    }
    if low.starts_with("firefox") {
        return ("firefox".into(), "Firefox".into(), "firefox".into());
    }
    if low.starts_with("python") {
        return ("python".into(), "Python".into(), "python".into());
    }
    if matches!(low.as_str(), "agy" | "antigravity") || low.starts_with("antigravity") {
        return ("antigravity".into(), "Antigravity".into(), "antigravity".into());
    }
    if low.starts_with("quickshell") || low == "qs" {
        return ("quickshell".into(), "Quickshell".into(), "utilities-terminal".into());
    }
    if matches!(low.as_str(), "kitty" | "kitten") {
        return ("kitty".into(), "Kitty".into(), "kitty".into());
    }
    if matches!(
        low.as_str(),
        "hyprland" | "xdg-desktop-portal-hyprland" | "hyprpolkitagent" | "hyprsunset" | "awww-daemon"
    ) {
        return ("hyprland".into(), "Hyprland".into(), "preferences-desktop-display".into());
    }
    if matches!(low.as_str(), "pipewire" | "wireplumber" | "pipewire-pulse") {
        return ("pipewire".into(), "PipeWire Audio".into(), "audio-card".into());
    }
    if low.starts_with("systemd") || matches!(low.as_str(), "dbus-daemon" | "dbus-broker") {
        return ("systemd".into(), "Systemd".into(), "preferences-system".into());
    }
    let mut chars = clean.chars();
    let cap = match chars.next() {
        Some(c) => format!("{}{}", c.to_uppercase(), chars.as_str()),
        None => comm.to_string(),
    };
    (low.clone(), cap, low)
}

struct ProcGroup {
    name: String,
    app_id: String,
    icon_name: String,
    pid: i64,
    count: i64,
    cpu: f64,
    mem_pct: f64,
    mem_mb: f64,
    max_rss: i64,
}

fn get_grouped_packages_json(sort_by: &str) -> String {
    let mut groups: HashMap<String, ProcGroup> = HashMap::new();
    if let Ok(out) = Command::new("ps")
        .args(["-eo", "pid=,comm=,%cpu=,%mem=,rss="])
        .output()
    {
        let s = String::from_utf8_lossy(&out.stdout);
        for line in s.lines() {
            let parts: Vec<&str> = line.split_whitespace().collect();
            if parts.len() < 5 {
                continue;
            }
            let Ok(pid) = parts[0].parse::<i64>() else { continue };
            let Ok(rss_kb) = parts[parts.len() - 1].parse::<i64>() else { continue };
            let Ok(mem_pct) = parts[parts.len() - 2].parse::<f64>() else { continue };
            let Ok(cpu_pct) = parts[parts.len() - 3].parse::<f64>() else { continue };
            let comm = parts[1..parts.len() - 3].join(" ");
            if comm == "ps" {
                continue;
            }
            let (key, label, icon_name) = normalize_pkg(&comm);
            let g = groups.entry(key).or_insert_with(|| ProcGroup {
                name: label,
                app_id: String::new(),
                icon_name,
                pid,
                count: 0,
                cpu: 0.0,
                mem_pct: 0.0,
                mem_mb: 0.0,
                max_rss: -1,
            });
            if g.app_id.is_empty() {
                g.app_id = g.icon_name.clone();
            }
            g.count += 1;
            g.cpu += cpu_pct;
            g.mem_pct += mem_pct;
            g.mem_mb += rss_kb as f64 / 1024.0;
            if rss_kb > g.max_rss {
                g.max_rss = rss_kb;
                g.pid = pid;
            }
        }
    }

    let mut items: Vec<ProcGroup> = groups
        .into_values()
        .filter(|g| g.cpu >= 0.1 || g.mem_mb >= 15.0)
        .collect();

    if sort_by == "mem" {
        items.sort_by(|a, b| b.mem_mb.total_cmp(&a.mem_mb));
    } else {
        items.sort_by(|a, b| b.cpu.total_cmp(&a.cpu));
    }
    items.truncate(25);

    let arr: Vec<String> = items
        .iter()
        .map(|g| {
            format!(
                "{{\"pid\":{},\"appId\":\"{}\",\"iconName\":\"{}\",\"name\":\"{}\",\"count\":{},\"cpu\":{:.1},\"memPct\":{:.1},\"memMb\":{:.1}}}",
                g.pid,
                json_escape(&g.app_id),
                json_escape(&g.icon_name),
                json_escape(&g.name),
                g.count,
                g.cpu,
                g.mem_pct,
                g.mem_mb
            )
        })
        .collect();
    format!("[{}]", arr.join(","))
}

pub fn run_json(sort_by: &str) -> String {
    format!(
        "{{\"system\":{},\"gpu\":{},\"mem\":{},\"disks\":{},\"websites\":[],\"processes\":{}}}",
        get_system_info_json(),
        get_gpu_info_json(),
        get_mem_info_json(),
        get_disks_json(),
        get_grouped_packages_json(sort_by)
    )
}

pub fn run(sort_by: &str) {
    println!("{}", run_json(sort_by));
}

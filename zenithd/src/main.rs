use std::env;
use std::fs;
use std::io::{self, Write};
use std::net::UdpSocket;
use std::path::Path;
use std::process::{self, Command};
use std::thread;
use std::time::{Duration, Instant};

mod audio_devices;
mod audio_streams;
mod battery;
mod bluetooth;
mod clip_paste;
mod desktop_apps;
mod serve;
mod sysmon;
mod wifi;

pub(crate) fn json_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out
}

pub(crate) fn read_ppid() -> Option<u32> {
    let stat = fs::read_to_string("/proc/self/stat").ok()?;
    let rparen = stat.rfind(')')?;
    let rest = stat.get(rparen + 2..)?;
    let mut parts = rest.split_whitespace();
    let _state = parts.next()?;
    parts.next()?.parse::<u32>().ok()
}

fn read_cpu() -> (u64, u64) {
    let Ok(s) = fs::read_to_string("/proc/stat") else {
        return (0, 0);
    };
    let Some(line) = s.lines().next() else {
        return (0, 0);
    };
    let vals: Vec<u64> = line
        .split_whitespace()
        .skip(1)
        .filter_map(|v| v.parse::<u64>().ok())
        .collect();
    if vals.len() < 4 {
        return (0, 0);
    }
    let idle = vals[3] + vals.get(4).copied().unwrap_or(0);
    (vals.iter().sum(), idle)
}

fn read_cpu_info() -> (String, String) {
    let mut model = String::new();
    let mut mhz = 0.0_f64;
    if let Ok(s) = fs::read_to_string("/proc/cpuinfo") {
        for line in s.lines() {
            if model.is_empty() && line.contains("model name") {
                if let Some((_, v)) = line.split_once(':') {
                    model = v.trim().to_string();
                }
            } else if mhz == 0.0 && line.contains("cpu MHz") {
                if let Some((_, v)) = line.split_once(':') {
                    if let Ok(parsed) = v.trim().parse::<f64>() {
                        mhz = parsed;
                    }
                }
            }
        }
    }
    let freq = if mhz > 0.0 {
        format!("{:.2}GHz", mhz / 1000.0)
    } else {
        "N/A".to_string()
    };
    (model, freq)
}

fn read_os_name() -> String {
    if let Ok(s) = fs::read_to_string("/etc/os-release") {
        for line in s.lines() {
            if let Some(rest) = line.strip_prefix("PRETTY_NAME=") {
                return rest.trim().trim_matches('"').to_string();
            }
        }
    }
    "Linux".to_string()
}

fn read_kernel() -> String {
    Command::new("uname")
        .arg("-r")
        .output()
        .ok()
        .and_then(|o| String::from_utf8(o.stdout).ok())
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn read_ip() -> String {
    let Ok(sock) = UdpSocket::bind("0.0.0.0:0") else {
        return String::new();
    };
    if sock.connect("1.1.1.1:80").is_err() {
        return String::new();
    }
    sock.local_addr()
        .map(|a| a.ip().to_string())
        .unwrap_or_default()
}

fn default_iface() -> String {
    if let Ok(s) = fs::read_to_string("/proc/net/route") {
        for line in s.lines().skip(1) {
            let cols: Vec<&str> = line.split_whitespace().collect();
            if cols.len() > 1 && cols[1] == "00000000" {
                return cols[0].to_string();
            }
        }
    }
    if let Ok(s) = fs::read_to_string("/proc/net/dev") {
        for line in s.lines() {
            if let Some((dev, _)) = line.split_once(':') {
                let dev = dev.trim();
                if !dev.is_empty() && dev != "lo" {
                    return dev.to_string();
                }
            }
        }
    }
    String::new()
}

fn read_net(iface: &str) -> (u64, u64) {
    if iface.is_empty() {
        return (0, 0);
    }
    if let Ok(s) = fs::read_to_string("/proc/net/dev") {
        for line in s.lines() {
            if let Some((name, rest)) = line.split_once(':') {
                if name.trim() == iface {
                    let cols: Vec<&str> = rest.split_whitespace().collect();
                    let rx = cols.first().and_then(|v| v.parse::<u64>().ok()).unwrap_or(0);
                    let tx = cols.get(8).and_then(|v| v.parse::<u64>().ok()).unwrap_or(0);
                    return (rx, tx);
                }
            }
        }
    }
    (0, 0)
}

fn parse_temp_raw(s: &str) -> Option<i32> {
    let v = s.trim().parse::<i32>().ok()?;
    let val = if v > 1000 { v / 1000 } else { v };
    if (10..=115).contains(&val) {
        Some(val)
    } else {
        None
    }
}

fn read_cpu_temp() -> i32 {
    if let Ok(entries) = fs::read_dir("/sys/class/hwmon") {
        for entry in entries.flatten() {
            let hwdir = entry.path();
            let Ok(name) = fs::read_to_string(hwdir.join("name")) else {
                continue;
            };
            let hw = name.trim().to_ascii_lowercase();
            if matches!(hw.as_str(), "coretemp" | "k10temp" | "zenpower" | "cpu_thermal") {
                if let Ok(s) = fs::read_to_string(hwdir.join("temp1_input")) {
                    if let Some(t) = parse_temp_raw(&s) {
                        return t;
                    }
                }
                if let Ok(files) = fs::read_dir(&hwdir) {
                    let mut paths: Vec<_> = files
                        .flatten()
                        .map(|e| e.path())
                        .filter(|p| {
                            p.file_name()
                                .and_then(|n| n.to_str())
                                .is_some_and(|n| n.starts_with("temp") && n.ends_with("_input"))
                        })
                        .collect();
                    paths.sort();
                    for p in paths {
                        if let Ok(s) = fs::read_to_string(p) {
                            if let Some(t) = parse_temp_raw(&s) {
                                return t;
                            }
                        }
                    }
                }
            }
        }
    }

    let mut max_temp = 0;
    for dir in ["/sys/class/hwmon", "/sys/class/thermal"] {
        if let Ok(entries) = fs::read_dir(dir) {
            for entry in entries.flatten() {
                let p = entry.path();
                if dir.ends_with("thermal") {
                    if let Ok(s) = fs::read_to_string(p.join("temp")) {
                        if let Some(t) = parse_temp_raw(&s) {
                            max_temp = max_temp.max(t);
                        }
                    }
                } else if let Ok(files) = fs::read_dir(&p) {
                    for f in files.flatten() {
                        let fp = f.path();
                        if fp
                            .file_name()
                            .and_then(|n| n.to_str())
                            .is_some_and(|n| n.starts_with("temp") && n.ends_with("_input"))
                        {
                            if let Ok(s) = fs::read_to_string(fp) {
                                if let Some(t) = parse_temp_raw(&s) {
                                    max_temp = max_temp.max(t);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    max_temp
}

fn read_mem() -> (i32, f64, f64) {
    let Ok(s) = fs::read_to_string("/proc/meminfo") else {
        return (0, 0.0, 0.0);
    };
    let mut total_kb = 0_u64;
    let mut avail_kb = 0_u64;
    for line in s.lines() {
        if line.starts_with("MemTotal:") {
            total_kb = line
                .split_whitespace()
                .nth(1)
                .and_then(|v| v.parse::<u64>().ok())
                .unwrap_or(0);
        } else if line.starts_with("MemAvailable:") {
            avail_kb = line
                .split_whitespace()
                .nth(1)
                .and_then(|v| v.parse::<u64>().ok())
                .unwrap_or(0);
        }
    }
    if total_kb == 0 {
        return (0, 0.0, 0.0);
    }
    let used_kb = total_kb.saturating_sub(avail_kb);
    let perc = ((used_kb as f64 / total_kb as f64) * 100.0).round() as i32;
    let used_gb = (used_kb as f64 / 1024.0 / 1024.0 * 10.0).round() / 10.0;
    let total_gb = (total_kb as f64 / 1024.0 / 1024.0 * 10.0).round() / 10.0;
    (perc, used_gb, total_gb)
}

fn read_fs_perc(home: &str) -> i32 {
    for target in [home, "/home", "/"] {
        if target.is_empty() || !Path::new(target).exists() {
            continue;
        }
        if let Ok(out) = Command::new("df").args(["-P", target]).output() {
            if let Ok(text) = String::from_utf8(out.stdout) {
                if let Some(line) = text.lines().nth(1) {
                    if let Some(pct_str) = line.split_whitespace().nth(4) {
                        if let Ok(p) = pct_str.trim_end_matches('%').parse::<i32>() {
                            if p > 0 {
                                return p;
                            }
                        }
                    }
                }
            }
        }
    }
    0
}

fn run_resources() {
    let interval = Duration::from_millis(2500);
    let startup_ppid = read_ppid();
    let (cpu_model, freq_str) = read_cpu_info();
    let arch = read_os_name();
    let kernel = read_kernel();
    let ip = read_ip();
    let home = env::var("HOME").unwrap_or_default();

    let (mut last_t, mut last_i) = read_cpu();
    let mut iface = default_iface();
    let (mut last_rx, mut last_tx) = read_net(&iface);
    let mut last_wall = Instant::now();
    let mut last_fs_check: Option<Instant> = None;
    let mut cached_fs = 0_i32;

    let mut out = io::BufWriter::new(io::stdout());
    loop {
        if let (Some(start), Some(cur)) = (startup_ppid, read_ppid()) {
            if cur != start {
                break;
            }
        }
        thread::sleep(interval);

        let (t, i) = read_cpu();
        let total_diff = t.saturating_sub(last_t);
        let idle_diff = i.saturating_sub(last_i);
        last_t = t;
        last_i = i;
        let cpu_overall = if total_diff > 0 {
            (((total_diff.saturating_sub(idle_diff)) as f64 / total_diff as f64) * 100.0)
                .round()
                .clamp(0.0, 100.0) as i32
        } else {
            0
        };

        let (mem_perc, mem_used_gb, mem_total_gb) = read_mem();
        let temp = read_cpu_temp();

        let load = fs::read_to_string("/proc/loadavg")
            .ok()
            .and_then(|s| s.split_whitespace().next().and_then(|v| v.parse::<f64>().ok()))
            .unwrap_or(0.0);
        let load_perc = (load * 10.0).round() as i32;

        let now = Instant::now();
        if last_fs_check.is_none_or(|prev| now.duration_since(prev) >= Duration::from_secs(30)) {
            cached_fs = read_fs_perc(&home);
            last_fs_check = Some(now);
        }

        iface = default_iface();
        let (rx, tx) = read_net(&iface);
        let dt = now.duration_since(last_wall).as_secs_f64().max(0.1);
        let net_down = if rx >= last_rx {
            ((rx - last_rx) as f64 / 1024.0 / dt) as i64
        } else {
            0
        };
        let net_up = if tx >= last_tx {
            ((tx - last_tx) as f64 / 1024.0 / dt) as i64
        } else {
            0
        };
        last_rx = rx;
        last_tx = tx;
        last_wall = now;

        let line = format!(
            "{{\"cpu\":{},\"net_iface\":\"{}\",\"net_down\":{},\"net_up\":{},\"mem\":{},\"mem_used_gb\":{:.1},\"mem_total_gb\":{:.1},\"temp\":{},\"load\":{},\"load_perc\":{},\"fs\":{},\"cpu_model\":\"{}\",\"freq\":\"{}\",\"arch\":\"{}\",\"kernel\":\"{}\",\"ip\":\"{}\"}}",
            cpu_overall,
            json_escape(&iface),
            net_down,
            net_up,
            mem_perc,
            mem_used_gb,
            mem_total_gb,
            temp,
            load,
            load_perc,
            cached_fs,
            json_escape(&cpu_model),
            json_escape(&freq_str),
            json_escape(&arch),
            json_escape(&kernel),
            json_escape(&ip),
        );

        if writeln!(out, "{line}").is_err() || out.flush().is_err() {
            break;
        }
    }
}

fn main() {
    let mut args = env::args().skip(1);
    match args.next().as_deref() {
        Some("resources") => run_resources(),
        Some("desktop-apps") => {
            if args.any(|a| a == "--watch") {
                desktop_apps::run_watch();
            } else {
                desktop_apps::run_scan();
            }
        }
        Some("audio-devices") => audio_devices::run(),
        Some("audio-streams") => audio_streams::run(),
        Some("battery") => battery::run(),
        Some("bluetooth") => {
            let do_full = args.any(|a| a == "--full");
            bluetooth::run(do_full);
        }
        Some("clip-paste") => {
            let img_dir = args.next().unwrap_or_default();
            clip_paste::run(&img_dir);
        }
        Some("serve") => serve::run(),
        Some("wifi") => {
            let rest: Vec<String> = args.collect();
            wifi::run(&rest);
        }
        Some("sysmon") => {
            let sort_by = args.next().unwrap_or_else(|| "cpu".to_string());
            sysmon::run(&sort_by);
        }
        Some("version") | Some("--version") | Some("-V") => {
            println!("zenithd {}", option_env!("CARGO_PKG_VERSION").unwrap_or("0.1.0"));
        }
        Some("help") | Some("--help") | Some("-h") | None => {
            println!(
                "zenithd - Rust backend daemon for zenith-shell\n\nCommands:\n  resources      Stream system resource telemetry as JSON lines\n  desktop-apps   Scan XDG .desktop entries (--watch for inotify stream)\n  audio-devices  List PipeWire audio sinks/sources as JSON\n  audio-streams  List PipeWire per-app audio streams as JSON\n  battery        Read sysfs battery and AC status as JSON\n  bluetooth      Read BlueZ adapter/device status as JSON (--full for all devices)\n  clip-paste     Read Wayland clipboard (uri-list, png, text) for Dropzone\n  wifi           NetworkManager Wi-Fi status/scan/connect/disconnect\n  sysmon         System telemetry snapshot (cpu|mem)\n  serve          Persistent stdin/stdout NDJSON multiplexer daemon"
            );
        }
        Some(other) => {
            eprintln!("zenithd: unknown command '{other}'");
            process::exit(2);
        }
    }
}

use std::collections::{HashMap, HashSet};
use std::process::Command;

use crate::json_escape;

#[derive(Clone, Debug)]
enum Json {
    Null,
    Bool(bool),
    Num(f64),
    Str(String),
    Arr(Vec<Json>),
    Obj(HashMap<String, Json>),
}

impl Json {
    fn as_obj(&self) -> Option<&HashMap<String, Json>> {
        match self {
            Json::Obj(m) => Some(m),
            _ => None,
        }
    }
    fn as_arr(&self) -> Option<&[Json]> {
        match self {
            Json::Arr(a) => Some(a),
            _ => None,
        }
    }
    fn as_str(&self) -> Option<&str> {
        match self {
            Json::Str(s) => Some(s),
            _ => None,
        }
    }
    fn as_bool(&self) -> Option<bool> {
        match self {
            Json::Bool(b) => Some(*b),
            _ => None,
        }
    }
    fn as_i64(&self) -> Option<i64> {
        match self {
            Json::Num(n) => Some(*n as i64),
            _ => None,
        }
    }
    fn dbus_data(&self) -> Option<&Json> {
        self.as_obj()?.get("data")
    }
}

struct Parser<'a> {
    bytes: &'a [u8],
    pos: usize,
}

impl<'a> Parser<'a> {
    fn new(input: &'a str) -> Self {
        Self {
            bytes: input.as_bytes(),
            pos: 0,
        }
    }

    fn skip_ws(&mut self) {
        while self.pos < self.bytes.len() {
            match self.bytes[self.pos] {
                b' ' | b'\t' | b'\r' | b'\n' => self.pos += 1,
                _ => break,
            }
        }
    }

    fn parse(&mut self) -> Option<Json> {
        self.skip_ws();
        let &b = self.bytes.get(self.pos)?;
        match b {
            b'{' => self.parse_obj(),
            b'[' => self.parse_arr(),
            b'"' => self.parse_str().map(Json::Str),
            b't' => self.consume(b"true").then_some(Json::Bool(true)),
            b'f' => self.consume(b"false").then_some(Json::Bool(false)),
            b'n' => self.consume(b"null").then_some(Json::Null),
            b'-' | b'0'..=b'9' => self.parse_num(),
            _ => None,
        }
    }

    fn consume(&mut self, lit: &[u8]) -> bool {
        if self.bytes.get(self.pos..self.pos + lit.len()) == Some(lit) {
            self.pos += lit.len();
            true
        } else {
            false
        }
    }

    fn parse_str(&mut self) -> Option<String> {
        if self.bytes.get(self.pos) != Some(&b'"') {
            return None;
        }
        self.pos += 1;
        let mut out = String::new();
        while self.pos < self.bytes.len() {
            let b = self.bytes[self.pos];
            self.pos += 1;
            if b == b'"' {
                return Some(out);
            }
            if b == b'\\' {
                let esc = *self.bytes.get(self.pos)?;
                self.pos += 1;
                match esc {
                    b'"' => out.push('"'),
                    b'\\' => out.push('\\'),
                    b'/' => out.push('/'),
                    b'b' => out.push('\u{0008}'),
                    b'f' => out.push('\u{000c}'),
                    b'n' => out.push('\n'),
                    b'r' => out.push('\r'),
                    b't' => out.push('\t'),
                    b'u' => {
                        let hex = std::str::from_utf8(self.bytes.get(self.pos..self.pos + 4)?).ok()?;
                        self.pos += 4;
                        let code = u32::from_str_radix(hex, 16).ok()?;
                        if let Some(ch) = char::from_u32(code) {
                            out.push(ch);
                        }
                    }
                    _ => out.push(esc as char),
                }
            } else {
                // Multi-byte UTF-8 sequence
                if b < 0x80 {
                    out.push(b as char);
                } else {
                    let start = self.pos - 1;
                    while self.pos < self.bytes.len() && (self.bytes[self.pos] & 0xC0) == 0x80 {
                        self.pos += 1;
                    }
                    if let Ok(s) = std::str::from_utf8(&self.bytes[start..self.pos]) {
                        out.push_str(s);
                    }
                }
            }
        }
        None
    }

    fn parse_num(&mut self) -> Option<Json> {
        let start = self.pos;
        if self.bytes.get(self.pos) == Some(&b'-') {
            self.pos += 1;
        }
        while let Some(&b) = self.bytes.get(self.pos) {
            if matches!(b, b'0'..=b'9' | b'.' | b'e' | b'E' | b'+' | b'-') {
                self.pos += 1;
            } else {
                break;
            }
        }
        let s = std::str::from_utf8(&self.bytes[start..self.pos]).ok()?;
        s.parse::<f64>().ok().map(Json::Num)
    }

    fn parse_arr(&mut self) -> Option<Json> {
        self.pos += 1;
        let mut arr = Vec::new();
        self.skip_ws();
        if self.bytes.get(self.pos) == Some(&b']') {
            self.pos += 1;
            return Some(Json::Arr(arr));
        }
        loop {
            arr.push(self.parse()?);
            self.skip_ws();
            match self.bytes.get(self.pos) {
                Some(&b',') => self.pos += 1,
                Some(&b']') => {
                    self.pos += 1;
                    return Some(Json::Arr(arr));
                }
                _ => return None,
            }
        }
    }

    fn parse_obj(&mut self) -> Option<Json> {
        self.pos += 1;
        let mut map = HashMap::new();
        self.skip_ws();
        if self.bytes.get(self.pos) == Some(&b'}') {
            self.pos += 1;
            return Some(Json::Obj(map));
        }
        loop {
            self.skip_ws();
            let key = self.parse_str()?;
            self.skip_ws();
            if self.bytes.get(self.pos) != Some(&b':') {
                return None;
            }
            self.pos += 1;
            let val = self.parse()?;
            map.insert(key, val);
            self.skip_ws();
            match self.bytes.get(self.pos) {
                Some(&b',') => self.pos += 1,
                Some(&b'}') => {
                    self.pos += 1;
                    return Some(Json::Obj(map));
                }
                _ => return None,
            }
        }
    }
}

fn is_mac_addr(s: &str) -> bool {
    let bytes = s.as_bytes();
    if bytes.len() != 17 {
        return false;
    }
    let sep = bytes[2];
    if sep != b':' && sep != b'-' {
        return false;
    }
    for (i, &b) in bytes.iter().enumerate() {
        if i % 3 == 2 {
            if b != sep {
                return false;
            }
        } else if !b.is_ascii_hexdigit() {
            return false;
        }
    }
    true
}

fn run_cmd(prog: &str, args: &[&str]) -> Option<String> {
    let out = Command::new(prog).args(args).output().ok()?;
    if !out.status.success() {
        return None;
    }
    Some(String::from_utf8_lossy(&out.stdout).trim().to_string())
}

fn run_cmd_lossy(prog: &str, args: &[&str]) -> String {
    Command::new(prog)
        .args(args)
        .output()
        .ok()
        .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
        .unwrap_or_default()
}

struct Device {
    address: String,
    name: String,
    has_name: bool,
    paired: bool,
    trusted: bool,
    connected: bool,
    icon: String,
    battery: i64,
}

fn format_devices(devices: &[Device]) -> String {
    let parts: Vec<String> = devices
        .iter()
        .map(|d| {
            format!(
                "{{\"address\":\"{}\",\"name\":\"{}\",\"hasName\":{},\"paired\":{},\"trusted\":{},\"isKnown\":{},\"connected\":{},\"icon\":\"{}\",\"battery\":{}}}",
                json_escape(&d.address),
                json_escape(&d.name),
                d.has_name,
                d.paired,
                d.trusted,
                d.paired || d.trusted,
                d.connected,
                json_escape(&d.icon),
                d.battery
            )
        })
        .collect();
    format!("[{}]", parts.join(","))
}

fn try_busctl(do_full: bool) -> Option<String> {
    let raw = run_cmd(
        "busctl",
        &[
            "--system",
            "call",
            "org.bluez",
            "/",
            "org.freedesktop.DBus.ObjectManager",
            "GetManagedObjects",
            "--json=short",
        ],
    )?;
    let root = Parser::new(&raw).parse()?;
    let objects = root.as_obj()?.get("data")?.as_arr()?.first()?.as_obj()?;

    let mut is_powered = false;
    let mut is_scanning = false;
    let mut devices = Vec::new();
    let mut connected_addrs = HashSet::new();
    let mut conn_name = String::new();
    let mut conn_addr = String::new();
    let mut conn_battery = -1_i64;
    let mut conn_icon = "bluetooth".to_string();

    for ifaces in objects.values() {
        let Some(imap) = ifaces.as_obj() else { continue };
        if let Some(ad) = imap.get("org.bluez.Adapter1").and_then(|v| v.as_obj()) {
            if ad.get("Powered").and_then(Json::dbus_data).and_then(Json::as_bool) == Some(true) {
                is_powered = true;
            }
            if ad.get("Discovering").and_then(Json::dbus_data).and_then(Json::as_bool) == Some(true) {
                is_scanning = true;
            }
        }
    }

    for ifaces in objects.values() {
        let Some(imap) = ifaces.as_obj() else { continue };
        let Some(dev) = imap.get("org.bluez.Device1").and_then(|v| v.as_obj()) else {
            continue;
        };
        let addr = dev
            .get("Address")
            .and_then(Json::dbus_data)
            .and_then(Json::as_str)
            .unwrap_or("")
            .to_string();
        let alias = dev
            .get("Alias")
            .and_then(Json::dbus_data)
            .and_then(Json::as_str)
            .filter(|s| !s.is_empty());
        let name_prop = dev
            .get("Name")
            .and_then(Json::dbus_data)
            .and_then(Json::as_str)
            .filter(|s| !s.is_empty());
        let name = alias.or(name_prop).unwrap_or(&addr).to_string();
        let paired = dev
            .get("Paired")
            .and_then(Json::dbus_data)
            .and_then(Json::as_bool)
            .unwrap_or(false);
        let trusted = dev
            .get("Trusted")
            .and_then(Json::dbus_data)
            .and_then(Json::as_bool)
            .unwrap_or(false);
        let connected = dev
            .get("Connected")
            .and_then(Json::dbus_data)
            .and_then(Json::as_bool)
            .unwrap_or(false);
        let icon = dev
            .get("Icon")
            .and_then(Json::dbus_data)
            .and_then(Json::as_str)
            .unwrap_or("bluetooth")
            .to_string();
        let batt = imap
            .get("org.bluez.Battery1")
            .and_then(|v| v.as_obj())
            .and_then(|b| b.get("Percentage"))
            .and_then(Json::dbus_data)
            .and_then(Json::as_i64)
            .unwrap_or(-1);

        let has_name = !name.is_empty() && !is_mac_addr(&name);

        if connected {
            connected_addrs.insert(addr.clone());
            if conn_addr.is_empty() {
                conn_addr = addr.clone();
                conn_name = name.clone();
                conn_battery = batt;
                conn_icon = icon.clone();
            }
        }

        if do_full || connected {
            devices.push(Device {
                address: addr,
                name,
                has_name,
                paired,
                trusted,
                connected,
                icon,
                battery: batt,
            });
        }
    }

    let devices_json = if do_full {
        format_devices(&devices)
    } else {
        "null".to_string()
    };

    Some(format!(
        "{{\"powered\":{},\"scanning\":{},\"connected\":{},\"connectedName\":\"{}\",\"connectedAddress\":\"{}\",\"connectedBattery\":{},\"connectedIcon\":\"{}\",\"serviceActive\":true,\"isServiceEnabled\":true,\"devices\":{}}}",
        is_powered,
        is_scanning,
        !connected_addrs.is_empty(),
        json_escape(&conn_name),
        json_escape(&conn_addr),
        conn_battery,
        json_escape(&conn_icon),
        devices_json
    ))
}

fn fallback_bluetoothctl(do_full: bool) -> String {
    let show = run_cmd_lossy("bluetoothctl", &["show"]);
    let is_powered = show.contains("Powered: yes");
    let is_scanning = show.contains("Discovering: yes");

    let all_raw = if do_full {
        run_cmd_lossy("bluetoothctl", &["devices"])
    } else {
        String::new()
    };
    let paired_raw = if do_full {
        let p = run_cmd_lossy("bluetoothctl", &["devices", "Paired"]);
        if p.is_empty() {
            run_cmd_lossy("bluetoothctl", &["paired-devices"])
        } else {
            p
        }
    } else {
        String::new()
    };
    let trusted_raw = if do_full {
        run_cmd_lossy("bluetoothctl", &["devices", "Trusted"])
    } else {
        String::new()
    };
    let connected_raw = run_cmd_lossy("bluetoothctl", &["devices", "Connected"]);

    let parse_addrs = |raw: &str| -> HashSet<String> {
        raw.lines()
            .filter_map(|l| {
                let mut parts = l.split_whitespace();
                if parts.next()? == "Device" {
                    Some(parts.next()?.to_string())
                } else {
                    None
                }
            })
            .collect()
    };

    let paired_addrs = if do_full { parse_addrs(&paired_raw) } else { HashSet::new() };
    let trusted_addrs = if do_full { parse_addrs(&trusted_raw) } else { HashSet::new() };
    let connected_addrs = parse_addrs(&connected_raw);

    let mut devices = Vec::new();
    if do_full {
        let mut seen = HashSet::new();
        for line in all_raw
            .lines()
            .chain(paired_raw.lines())
            .chain(trusted_raw.lines())
            .chain(connected_raw.lines())
        {
            let parts: Vec<&str> = line.split_whitespace().collect();
            if parts.len() >= 2 && parts[0] == "Device" {
                let addr = parts[1].to_string();
                if !seen.insert(addr.clone()) {
                    continue;
                }
                let raw_name = if parts.len() > 2 {
                    parts[2..].join(" ")
                } else {
                    addr.clone()
                };
                let has_name = parts.len() > 2 && !is_mac_addr(&raw_name);
                devices.push(Device {
                    paired: paired_addrs.contains(&addr),
                    trusted: trusted_addrs.contains(&addr),
                    connected: connected_addrs.contains(&addr),
                    address: addr,
                    name: raw_name,
                    has_name,
                    icon: "bluetooth".to_string(),
                    battery: -1,
                });
            }
        }
    }

    let conn_addr = connected_addrs.iter().next().cloned().unwrap_or_default();
    let service_active = run_cmd_lossy("systemctl", &["is-active", "bluetooth.service"]) == "active";
    let is_enabled = if do_full {
        run_cmd_lossy("systemctl", &["is-enabled", "bluetooth.service"]) == "enabled"
    } else {
        true
    };
    let devices_json = if do_full {
        format_devices(&devices)
    } else {
        "null".to_string()
    };

    format!(
        "{{\"powered\":{},\"scanning\":{},\"connected\":{},\"connectedName\":\"\",\"connectedAddress\":\"{}\",\"connectedBattery\":-1,\"connectedIcon\":\"bluetooth\",\"serviceActive\":{},\"isServiceEnabled\":{},\"devices\":{}}}",
        is_powered,
        is_scanning,
        !connected_addrs.is_empty(),
        json_escape(&conn_addr),
        service_active,
        is_enabled,
        devices_json
    )
}

pub fn run_json(do_full: bool) -> String {
    try_busctl(do_full).unwrap_or_else(|| fallback_bluetoothctl(do_full))
}

pub fn run(do_full: bool) {
    println!("{}", run_json(do_full));
}

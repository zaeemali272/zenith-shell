use std::collections::{BTreeMap, HashSet};
use std::env;
use std::fs;
use std::io::{self, Write};
use std::os::raw::{c_int, c_void};
use std::path::{Path, PathBuf};
use std::thread;
use std::time::{Duration, Instant};

use crate::{json_escape, read_ppid};

struct DesktopEntry {
    id: String,
    desktop_id: String,
    name: String,
    icon: String,
    generic_name: String,
    comment: String,
    categories: String,
    exec: String,
}

fn app_dirs() -> Vec<PathBuf> {
    let home = env::var("HOME").unwrap_or_else(|_| "/home/user".to_string());
    let user = env::var("USER").unwrap_or_else(|_| {
        Path::new(&home)
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("user")
            .to_string()
    });
    let xdg_home = env::var("XDG_DATA_HOME").unwrap_or_else(|_| format!("{home}/.local/share"));
    let xdg_dirs = env::var("XDG_DATA_DIRS").unwrap_or_else(|_| "/usr/local/share:/usr/share".to_string());

    let mut candidates = vec![
        format!("{xdg_home}/applications"),
        format!("{home}/.local/share/flatpak/exports/share/applications"),
        "/var/lib/flatpak/exports/share/applications".to_string(),
        format!("{home}/.nix-profile/share/applications"),
        format!("/etc/profiles/per-user/{user}/share/applications"),
        "/run/current-system/sw/share/applications".to_string(),
    ];
    for d in xdg_dirs.split(':').filter(|s| !s.is_empty()) {
        candidates.push(format!("{d}/applications"));
    }

    let mut seen = HashSet::new();
    let mut ordered = Vec::new();
    for c in candidates {
        let p = PathBuf::from(&c);
        let norm = fs::canonicalize(&p).unwrap_or(p);
        if seen.insert(norm.clone()) {
            ordered.push(norm);
        }
    }
    ordered
}

fn collect_desktop_files(base: &Path, dir: &Path, out: &mut Vec<(String, PathBuf)>) {
    let Ok(rd) = fs::read_dir(dir) else {
        return;
    };
    for entry in rd.flatten() {
        let path = entry.path();
        let Ok(meta) = fs::metadata(&path) else {
            continue;
        };
        if meta.is_dir() {
            collect_desktop_files(base, &path, out);
        } else if path.extension().and_then(|s| s.to_str()) == Some("desktop") {
            if let Ok(rel) = path.strip_prefix(base) {
                let desktop_id = rel.to_string_lossy().replace(std::path::MAIN_SEPARATOR, "-");
                out.push((desktop_id, path));
            }
        }
    }
}

fn parse_desktop_file(desktop_id: &str, path: &Path) -> Option<Option<DesktopEntry>> {
    let content = fs::read_to_string(path).ok()?;
    let mut in_section = false;
    let mut entry_type = String::new();
    let mut hidden = false;
    let mut no_display = false;
    let mut name = String::new();
    let mut icon = String::new();
    let mut generic_name = String::new();
    let mut comment = String::new();
    let mut categories = String::new();
    let mut exec = String::new();

    for raw_line in content.lines() {
        let line = raw_line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        if line.starts_with('[') && line.ends_with(']') {
            if in_section {
                break;
            }
            in_section = line == "[Desktop Entry]";
            continue;
        }
        if !in_section {
            continue;
        }
        let Some((k, v)) = line.split_once('=') else {
            continue;
        };
        let key = k.trim();
        let val = v.trim();
        match key {
            "Type" => entry_type = val.to_string(),
            "Hidden" => hidden = val.eq_ignore_ascii_case("true"),
            "NoDisplay" => no_display = val.eq_ignore_ascii_case("true"),
            "Name" => {
                if name.is_empty() {
                    name = val.to_string();
                }
            }
            "Icon" => icon = val.to_string(),
            "GenericName" => {
                if generic_name.is_empty() {
                    generic_name = val.to_string();
                }
            }
            "Comment" => {
                if comment.is_empty() {
                    comment = val.to_string();
                }
            }
            "Categories" => categories = val.to_string(),
            "Exec" => exec = val.to_string(),
            _ => {}
        }
    }

    if entry_type != "Application" {
        return None;
    }
    if hidden || no_display {
        return Some(None);
    }
    let app_id = desktop_id.strip_suffix(".desktop").unwrap_or(desktop_id).to_string();
    Some(Some(DesktopEntry {
        id: app_id,
        desktop_id: desktop_id.to_string(),
        name,
        icon,
        generic_name,
        comment,
        categories,
        exec,
    }))
}

fn scan_entries() -> Vec<DesktopEntry> {
    let mut seen_ids: BTreeMap<String, Option<DesktopEntry>> = BTreeMap::new();
    for base in app_dirs() {
        if !base.is_dir() {
            continue;
        }
        let mut files = Vec::new();
        collect_desktop_files(&base, &base, &mut files);
        for (desktop_id, path) in files {
            if seen_ids.contains_key(&desktop_id) {
                continue;
            }
            if let Some(parsed) = parse_desktop_file(&desktop_id, &path) {
                seen_ids.insert(desktop_id, parsed);
            }
        }
    }

    let mut out: Vec<DesktopEntry> = seen_ids
        .into_values()
        .flatten()
        .filter(|e| !e.name.is_empty())
        .collect();
    out.sort_by(|a, b| a.name.to_lowercase().cmp(&b.name.to_lowercase()));
    out
}

pub fn run_scan_json() -> String {
    let entries = scan_entries();
    let mut out = String::from("[");
    for (i, e) in entries.iter().enumerate() {
        if i > 0 {
            out.push(',');
        }
        out.push_str(&format!(
            "{{\"id\":\"{}\",\"desktopId\":\"{}\",\"name\":\"{}\",\"icon\":\"{}\",\"genericName\":\"{}\",\"comment\":\"{}\",\"categories\":\"{}\",\"exec\":\"{}\"}}",
            json_escape(&e.id),
            json_escape(&e.desktop_id),
            json_escape(&e.name),
            json_escape(&e.icon),
            json_escape(&e.generic_name),
            json_escape(&e.comment),
            json_escape(&e.categories),
            json_escape(&e.exec),
        ));
    }
    out.push(']');
    out
}

pub fn run_scan() {
    let mut out = io::BufWriter::new(io::stdout().lock());
    let _ = writeln!(out, "{}", run_scan_json());
    let _ = out.flush();
}

#[repr(C)]
struct PollFd {
    fd: c_int,
    events: i16,
    revents: i16,
}

extern "C" {
    fn inotify_init1(flags: c_int) -> c_int;
    fn inotify_add_watch(fd: c_int, pathname: *const u8, mask: u32) -> c_int;
    fn poll(fds: *mut PollFd, nfds: usize, timeout: c_int) -> c_int;
    fn read(fd: c_int, buf: *mut c_void, count: usize) -> isize;
    fn close(fd: c_int) -> c_int;
}

const IN_NONBLOCK: c_int = 0o0004000;
const IN_CLOEXEC: c_int = 0o2000000;
const IN_MODIFY: u32 = 0x0000_0002;
const IN_MOVED_FROM: u32 = 0x0000_0040;
const IN_MOVED_TO: u32 = 0x0000_0080;
const IN_CREATE: u32 = 0x0000_0100;
const IN_DELETE: u32 = 0x0000_0200;
const IN_DELETE_SELF: u32 = 0x0000_0400;
const IN_MOVE_SELF: u32 = 0x0000_0800;
const WATCH_MASK: u32 = IN_MODIFY | IN_MOVED_FROM | IN_MOVED_TO | IN_CREATE | IN_DELETE | IN_DELETE_SELF | IN_MOVE_SELF;

fn add_watches(fd: c_int) {
    let mut targets = HashSet::new();
    for d in app_dirs() {
        if d.is_dir() {
            if let Ok(real) = fs::canonicalize(&d) {
                targets.insert(real);
            }
            targets.insert(d.clone());
        }
        if let Some(parent) = d.parent() {
            if parent.is_dir() {
                targets.insert(parent.to_path_buf());
            }
        }
    }
    for t in targets {
        if let Some(s) = t.to_str() {
            let mut cstr = s.as_bytes().to_vec();
            cstr.push(0);
            unsafe {
                inotify_add_watch(fd, cstr.as_ptr(), WATCH_MASK);
            }
        }
    }
}

pub fn run_watch() {
    let start_ppid = match read_ppid() {
        Some(p) if p > 1 => p,
        _ => return,
    };

    let fd = unsafe { inotify_init1(IN_NONBLOCK | IN_CLOEXEC) };
    if fd < 0 {
        return;
    }
    add_watches(fd);

    let mut out = io::stdout().lock();
    let mut buf = [0u8; 65536];
    let mut pending_since: Option<Instant> = None;

    loop {
        if read_ppid() != Some(start_ppid) {
            break;
        }
        let timeout_ms = if pending_since.is_some() { 250 } else { 2000 };
        let mut pfd = PollFd {
            fd,
            events: 1, // POLLIN
            revents: 0,
        };
        let ready = unsafe { poll(&mut pfd as *mut PollFd, 1, timeout_ms) };
        if ready > 0 && (pfd.revents & 1) != 0 {
            let mut saw_relevant = false;
            loop {
                let n = unsafe { read(fd, buf.as_mut_ptr() as *mut c_void, buf.len()) };
                if n <= 0 {
                    break;
                }
                let n = n as usize;
                let mut idx = 0;
                while idx + 16 <= n {
                    let mask = u32::from_ne_bytes(buf[idx + 4..idx + 8].try_into().unwrap());
                    let len = u32::from_ne_bytes(buf[idx + 12..idx + 16].try_into().unwrap()) as usize;
                    idx += 16;
                    if idx + len > n {
                        break;
                    }
                    let name_bytes = &buf[idx..idx + len];
                    let end = name_bytes.iter().position(|&b| b == 0).unwrap_or(name_bytes.len());
                    let name = String::from_utf8_lossy(&name_bytes[..end]);
                    idx += len;
                    if name.is_empty()
                        || name.ends_with(".desktop")
                        || name == "applications"
                        || (mask & (IN_DELETE_SELF | IN_MOVE_SELF)) != 0
                    {
                        saw_relevant = true;
                    }
                }
            }
            if saw_relevant && pending_since.is_none() {
                pending_since = Some(Instant::now());
            }
        }

        if let Some(since) = pending_since {
            if since.elapsed() >= Duration::from_millis(250) {
                pending_since = None;
                add_watches(fd);
                if writeln!(out, "changed").is_err() || out.flush().is_err() {
                    break;
                }
            }
        } else {
            thread::yield_now();
        }
    }

    unsafe {
        close(fd);
    }
}

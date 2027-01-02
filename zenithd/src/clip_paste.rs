use std::fs;
use std::path::Path;
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};

pub fn run_text(img_dir: &str) -> String {
    let Ok(types_out) = Command::new("wl-paste").arg("--list-types").output() else {
        return String::new();
    };
    let types = String::from_utf8_lossy(&types_out.stdout);
    let has_uri = types.lines().any(|l| l.trim() == "text/uri-list");
    let has_png = types.lines().any(|l| l.trim() == "image/png");

    if has_uri {
        let Ok(out) = Command::new("wl-paste")
            .args(["--type", "text/uri-list"])
            .output()
        else {
            return String::new();
        };
        let mut lines = Vec::new();
        for line in String::from_utf8_lossy(&out.stdout).lines() {
            let trimmed = line.trim();
            if !trimmed.is_empty() && !trimmed.starts_with('#') {
                lines.push(format!("URI:{trimmed}"));
            }
        }
        return lines.join("\n");
    }

    if has_png {
        if !img_dir.is_empty() {
            let _ = fs::create_dir_all(img_dir);
            let ts = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .map(|d| d.as_millis())
                .unwrap_or(0);
            let path = Path::new(img_dir).join(format!("clip_{ts}.png"));
            if let Ok(out) = Command::new("wl-paste")
                .args(["--type", "image/png"])
                .output()
            {
                if !out.stdout.is_empty() && fs::write(&path, &out.stdout).is_ok() {
                    return format!("URI:file://{}", path.to_string_lossy());
                }
            }
        }
        return String::new();
    }

    let Ok(out) = Command::new("wl-paste").arg("--no-newline").output() else {
        return String::new();
    };
    let txt = String::from_utf8_lossy(&out.stdout);
    if !txt.trim().is_empty() {
        format!("TXT:{txt}")
    } else {
        String::new()
    }
}

pub fn run(img_dir: &str) {
    let out = run_text(img_dir);
    if !out.is_empty() {
        println!("{out}");
    }
}

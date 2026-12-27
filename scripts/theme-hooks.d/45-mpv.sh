#!/usr/bin/env bash
# Hook: MPV + uosc dynamic Material 3 theme generator
# Generates ~/.config/mpv/script-opts/uosc.conf and ~/.config/mpv/theme.conf with Zenith palette
set -euo pipefail

PALETTE="${1:-${XDG_CACHE_HOME:-$HOME/.cache}/zenith/colors.json}"
[[ -f "$PALETTE" ]] || exit 0

MPV_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/mpv"
OPTS_DIR="$MPV_DIR/script-opts"
SCRIPTS_DIR="$MPV_DIR/scripts"
mkdir -p "$OPTS_DIR" "$SCRIPTS_DIR"

# Repair broken uosc symlink if nix store path was garbage-collected
if [[ -L "$SCRIPTS_DIR/uosc" && ! -e "$SCRIPTS_DIR/uosc" ]]; then
    LIVE_UOSC=$(ls -d /nix/store/*-uosc-*/share/mpv/scripts/uosc 2>/dev/null | head -n 1 || true)
    if [[ -n "$LIVE_UOSC" ]]; then
        ln -sfn "$LIVE_UOSC" "$SCRIPTS_DIR/uosc"
    fi
fi

python3 - "$PALETTE" "$OPTS_DIR/uosc.conf" "$MPV_DIR/theme.conf" <<'EOF'
import json, sys, os

pal_path, conf_path, theme_path = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    with open(pal_path) as f:
        p = json.load(f)
except Exception:
    sys.exit(0)

def strip_hash(c):
    return str(c).lstrip('#')

def with_hash(c):
    s = strip_hash(c)
    return f"#{s}"

# M3 Color Tokens
bg = strip_hash(p.get('surface_container_lowest', p.get('background', '#121212')))
surf = strip_hash(p.get('surface_container_low', p.get('surface', '#1a1a1a')))
surf_high = strip_hash(p.get('surface_container_high', '#262626'))
pri = strip_hash(p.get('primary', '#cba6f7'))
on_pri = strip_hash(p.get('on_primary', '#000000'))
sec = strip_hash(p.get('secondary', '#89b4fa'))
fg = strip_hash(p.get('on_surface', '#f1dfdb'))
outl = strip_hash(p.get('outline', '#9a8f80'))
err = strip_hash(p.get('error', '#ffb4ab'))

uosc_conf = f"""# Zenith Material Design 3 configuration for uosc (mpv)
# Auto-generated dynamically by Zenith Shell

# Timeline layout
timeline_style=bar
timeline_line_width=2
timeline_size=36
timeline_border=0
timeline_step=5
timeline_persistency=
timeline_cache=yes

# Progress bar at window bottom
progress=windowed
progress_size=2
progress_line_width=20

# Rich Material 3 Controls
controls=menu,gap,subtitles,<has_many_audio>audio,<has_many_video>video,gap,space,speed,space,shuffle,loop-playlist,prev,items,next,gap,play-pause,gap,fullscreen
controls_size=34
controls_margin=12
controls_spacing=6
controls_persistency=

# Sleek borderless top bar
top_bar=no-border
top_bar_size=38
top_bar_title=yes
top_bar_controls=right
top_bar_flash_on=video,audio

# Volume & Speed
volume=right
volume_size=36
volume_border=0
speed_step=0.1

# Aesthetics & Geometry
border_radius=12
font_scale=1.05
animation_duration=140
proximity_in=48
proximity_out=120
pause_indicator=flash

# Dynamic Material Design 3 Palette
color=foreground={pri},foreground_text={on_pri},background={bg},background_text={fg},curtain={bg},match={pri},heatmap={sec},window_border={surf_high},success={pri},error={err}
opacity=timeline=0.92,position=1,chapters=0.85,slider=0.95,slider_gauge=1,controls=0.85,speed=0.75,menu=0.96,submenu=0.65,border=1,title=1,tooltip=1,thumbnail=1,curtain=0.85
"""

theme_conf = f"""# Zenith Material Design 3 MPV Theme
# Auto-generated dynamically by Zenith Shell

background-color="{with_hash(bg)}"
osd-font="Quicksand"
osd-font-size=28
osd-color="{with_hash(fg)}"
osd-border-color="{with_hash(bg)}"
osd-back-color="#CC{bg}"
sub-font="Quicksand"
sub-color="{with_hash(fg)}"
sub-border-color="{with_hash(bg)}"
sub-back-color="#99{bg}"
"""

with open(conf_path, 'w') as f:
    f.write(uosc_conf)

with open(theme_path, 'w') as f:
    f.write(theme_conf)

print(f"Updated MPV uosc theme at {conf_path} and {theme_path}")
EOF

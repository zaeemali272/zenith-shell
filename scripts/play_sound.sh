#!/usr/bin/env bash
# Cross-distro notification & alert sound player for zenith-shell.
# Works across NixOS, Arch, Fedora, Debian, Void, etc. with graceful no-op fallback.
set -uo pipefail

EVENT="${1:-message-new-instant}"

candidates=()
if [ -f "$EVENT" ]; then
    sound_file="$EVENT"
else
    case "$EVENT" in
        message|message-new-instant) candidates=(message-new-instant message bell dialog-information) ;;
        bell)                        candidates=(bell message-new-instant message) ;;
        complete)                    candidates=(complete message-new-instant bell) ;;
        dialog-information|chime)    candidates=(dialog-information complete message-new-instant) ;;
        call)                        candidates=(phone-incoming-call alarm-clock-elapsed bell) ;;
        battery-low)                 candidates=(battery-low dialog-warning bell) ;;
        battery-critical)            candidates=(dialog-error battery-low alarm-clock-elapsed bell) ;;
        *)                           candidates=("$EVENT" message-new-instant bell) ;;
    esac

    search_dirs=()
    if [ -n "${XDG_DATA_HOME:-}" ]; then
        search_dirs+=("$XDG_DATA_HOME")
    elif [ -n "${HOME:-}" ]; then
        search_dirs+=("$HOME/.local/share")
    fi

    if [ -n "${XDG_DATA_DIRS:-}" ]; then
        IFS=':' read -r -a xdg_dirs <<< "$XDG_DATA_DIRS"
        search_dirs+=("${xdg_dirs[@]}")
    fi

    # Standard fallbacks for NixOS and FHS distros (Arch/Debian/Fedora/etc.)
    search_dirs+=(
        "/run/current-system/sw/share"
        "/usr/local/share"
        "/usr/share"
    )

    sound_file=""
    for name in "${candidates[@]}"; do
        for dir in "${search_dirs[@]}"; do
            [ -n "$dir" ] || continue
            for ext in oga ogg wav; do
                path="$dir/sounds/freedesktop/stereo/${name}.${ext}"
                if [ -f "$path" ]; then
                    sound_file="$path"
                    break 3
                fi
            done
        done
    done
fi

play_file() {
    local f="$1"
    if command -v pw-play >/dev/null 2>&1; then
        pw-play "$f" >/dev/null 2>&1 && return 0
    fi
    if command -v paplay >/dev/null 2>&1; then
        paplay "$f" >/dev/null 2>&1 && return 0
    fi
    if command -v ffplay >/dev/null 2>&1; then
        ffplay -nodisp -autoexit -loglevel quiet "$f" >/dev/null 2>&1 && return 0
    fi
    if command -v mpv >/dev/null 2>&1; then
        mpv --no-video --really-quiet "$f" >/dev/null 2>&1 && return 0
    fi
    return 1
}

if [ -n "${sound_file:-}" ]; then
    play_file "$sound_file" && exit 0
fi

if command -v canberra-gtk-play >/dev/null 2>&1; then
    for name in "${candidates[@]:-$EVENT}"; do
        canberra-gtk-play -i "$name" >/dev/null 2>&1 && exit 0
    done
fi

exit 0

#!/usr/bin/env bash
# Zenith Shell (Quickshell) launcher & IPC CLI.
#
#   launch.sh start|stop|restart      manage the shell process
#   launch.sh <action>                toggle a surface (see --help)
#
# Keybinds do not go through here: Hyprland-dots binds them to the shell's
# native global shortcuts (hl.dsp.global("zenith:...")), which costs no
# process at all. This script is for terminals, scripts and anything that is
# not the compositor.
set -uo pipefail

SHELL_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
# Auto-detect active Wayland socket if not explicitly exported in caller's environment
detect_wayland_display() {
    if [ -n "${WAYLAND_DISPLAY:-}" ]; then
        echo "$WAYLAND_DISPLAY"
        return
    fi
    local sock
    sock="$(ls -1 "$XDG_RUNTIME_DIR"/wayland-* 2>/dev/null | head -n1 || true)"
    if [ -n "$sock" ]; then
        basename "$sock"
    else
        echo "wayland-1"
    fi
}
export WAYLAND_DISPLAY="$(detect_wayland_display)"
export ZENITH_ROOT="$SHELL_DIR"
export QML_IMPORT_PATH="$SHELL_DIR"
export QML2_IMPORT_PATH="$SHELL_DIR"

# Matched on the command line, not the process name: on NixOS the binary is a
# wrapper whose comm is ".quickshell-wra", so `pkill -x quickshell` never
# matched anything and every "restart" started a second shell beside the
# first (two bars, every keybind firing twice).
shell_pids() {
    pgrep -f '(^|/)(\.?)quickshell(-wra)?( |$)' 2>/dev/null
}

is_running() {
    [ -n "$(shell_pids)" ]
}

stop_shell() {
    local pids
    pids="$(shell_pids)"
    [ -n "$pids" ] || return 0
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null
    for _ in $(seq 1 20); do
        is_running || return 0
        sleep 0.05
    done
    # shellcheck disable=SC2086
    kill -9 $(shell_pids) 2>/dev/null || true
}

start_shell() {
    echo "Starting Quickshell..."
    (
        cd "$SHELL_DIR"
        export QSG_RHI_BACKEND=opengl
        export QSG_RENDER_LOOP=threaded
        export QML_DISABLE_DISK_CACHE=0
        export QT_QUICK_CONTROLS_STYLE=Basic
        export QSG_RHI_PREFER_SOFTWARE_RENDERER=0
        export MALLOC_ARENA_MAX=2
        export MALLOC_TRIM_THRESHOLD_=131072

        # Do not export LD_PRELOAD here: child apps launched via DesktopEntry.execute()
        # inherit quickshell's environment, and 64-bit jemalloc/mimalloc breaks 32-bit
        # and containerized apps (e.g. Steam / steamwebhelper).

        quickshell -d -p "$SHELL_DIR" >/dev/null 2>&1
    )
}

# Fastest first. Writing to the FIFO the shell already reads is a single
# open+write; `quickshell ipc` is a Qt client start-up (~100ms). The FIFO open
# blocks when nobody is reading, so it is bounded by a timeout and falls
# through to ipc, which also covers a shell started from somewhere else.
send_cmd() {
    local cmd="$1"

    if ! is_running; then
        start_shell
        sleep 0.8
    fi

    # Native Hyprland global shortcut dispatcher (fastest Wayland protocol
    # IPC). hyprctl syntax is `dispatch global zenith:<name>`; the
    # hl.dsp.global(...) form is Lua config syntax, not a dispatcher, and
    # hyprctl rejects it. Global shortcuts carry no argument, so commands
    # with one (dashboard:pomodoro, settings:bar, ...) fall through to IPC
    # below, which passes the full command. `qs` is not a registered
    # shortcut name, so normalise it to the one that is.
    local base_cmd="${cmd%%:*}"
    [ "$base_cmd" = "qs" ] && base_cmd="quicksettings"
    if [[ "$cmd" != *:* ]] && command -v hyprctl >/dev/null 2>&1 \
        && [ "$(hyprctl dispatch global "zenith:$base_cmd" 2>/dev/null)" = "ok" ]; then
        return 0
    fi

    local qs_pid
    qs_pid="$(shell_pids | head -1)"
    { [ -n "$qs_pid" ] && quickshell ipc --pid "$qs_pid" call zenith:menu toggle "$cmd" >/dev/null 2>&1; } \
        || quickshell ipc -p "$SHELL_DIR" call zenith:menu toggle "$cmd" >/dev/null 2>&1 \
        || quickshell ipc call zenith:menu toggle "$cmd" >/dev/null 2>&1
}

show_usage() {
    cat <<USAGE
Zenith Shell CLI

Usage: $(basename "$0") <command>

Process:
  start                       Start Quickshell if it is not running
  stop                        Stop Quickshell
  restart | reload            Restart Quickshell
  toggle                      Stop it if running, start it otherwise

Surfaces (each toggles):
  launcher | applauncher      App launcher
  clipboard | clip            Clipboard history
  emoji                       Emoji picker
  dashboard | overview        Dashboard
  dashboard:<tab>             Dashboard on a tab: pomodoro, roadmap, mail, wallpaper
  wallpaper                   Wallpaper tab
  pomodoro | roadmap | mail   Focus / roadmap / mail tabs
  quicksettings | qs          Unified quick settings
  wifi | network              Wi-Fi quick settings
  bluetooth | bt              Bluetooth quick settings
  volume | audio              Audio quick settings
  powerprofile | prof         Power profile quick settings
  battery | pwr               Battery quick settings
  power | sys                 Session / power menu
  settings | config           Settings window
  cheatsheet | help           Keybindings cheatsheet overlay
  display | resolution | project Displays & screen resolution settings
  lock                        Lock the session
  close | close_all           Close every open menu

Any other word is sent to the shell unchanged.
USAGE
}

case "${1:-}" in
    start)
        if is_running; then echo "Quickshell is already running."; else start_shell; fi
        ;;
    stop)
        echo "Stopping Quickshell..."
        stop_shell
        ;;
    restart|reload)
        echo "Restarting Quickshell..."
        stop_shell
        start_shell
        ;;
    toggle)
        if is_running; then echo "Stopping Quickshell..."; stop_shell; else start_shell; fi
        ;;
    ""|-h|--help|help)
        show_usage
        ;;
    *)
        # shell.qml normalises aliases (bt, prof, sys, ...) itself.
        if [ -n "${2:-}" ]; then
            send_cmd "$1:$2"
        else
            send_cmd "$1"
        fi
        ;;
esac

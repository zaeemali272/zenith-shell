#!/usr/bin/env bash
# Headless Quickshell config-load check for CI.
#
# Loads shell.qml for real under a headless sway (pixman/software rendering,
# no GPU, no seat) and fails if the configuration does not load, the process
# dies, or the log carries QML type/default-property errors. This is the
# runtime half of the gate: qmllint (tests/qmllint.sh) cannot resolve
# Quickshell's runtime-registered types, and this cannot see files that are
# only instantiated lazily behind a menu toggle (tests/smoke.sh drives those
# locally under Hyprland).
#
# Unlike tests/smoke.sh this never SKIPs: in CI a missing compositor/binary
# or a compositor that fails to start is a failure, not a pass. It also does
# not reuse a running session -- XDG dirs, HOME and the D-Bus session are
# throwaway, and any Hyprland signature from the environment is dropped so
# the test shell cannot talk to a real compositor. Hyprland-specific IPC
# will therefore log noise on sway; those lines are filtered below, while
# QML load errors are not.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() { echo "  FAIL  $*"; exit 1; }

command -v sway >/dev/null 2>&1 || fail "sway not available"
command -v quickshell >/dev/null 2>&1 || fail "quickshell not available"

# Own D-Bus session, so notification/MPRIS/tray registration cannot reach a
# real session bus (and exists at all on a bare CI runner).
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -z "${ZENITH_HEADLESS_IN_DBUS:-}" ] \
    && command -v dbus-run-session >/dev/null 2>&1; then
    ZENITH_HEADLESS_IN_DBUS=1 exec dbus-run-session -- bash "$0" "$@"
fi

WORK="$(mktemp -d -t zenith-headless-XXXXXX)"
SWAY_PID=""
QS_PID=""
cleanup() {
    [ -n "$QS_PID" ] && kill "$QS_PID" 2>/dev/null
    # quickshell may re-exec itself; in CI nothing else matches this config.
    pkill -f "quickshell -p $REPO" 2>/dev/null
    [ -n "$SWAY_PID" ] && kill "$SWAY_PID" 2>/dev/null
    sleep 0.5
    rm -rf "$WORK"
}
trap cleanup EXIT

mkdir -p "$WORK/runtime" "$WORK/home" "$WORK/config" "$WORK/cache" "$WORK/state" "$WORK/data"
chmod 700 "$WORK/runtime"
printf 'output HEADLESS-1 resolution 1920x1080 position 0,0\ndefault_border none\n' > "$WORK/sway.conf"

export XDG_RUNTIME_DIR="$WORK/runtime"
export HOME="$WORK/home"
export XDG_CONFIG_HOME="$WORK/config"
export XDG_CACHE_HOME="$WORK/cache"
export XDG_STATE_HOME="$WORK/state"
export XDG_DATA_HOME="$WORK/data"
export XDG_SESSION_TYPE=wayland
export WLR_BACKENDS=headless
export WLR_RENDERER=pixman
export WLR_LIBINPUT_NO_DEVICES=1
export LIBGL_ALWAYS_SOFTWARE=1
export QT_QPA_PLATFORM=wayland
export QT_QUICK_BACKEND=software
export QT_QUICK_CONTROLS_STYLE=Basic
export ZENITH_ROOT="$REPO"
export QML_IMPORT_PATH="$REPO"
export QML2_IMPORT_PATH="$REPO"
unset HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY DISPLAY SWAYSOCK NIRI_SOCKET

sway --unsupported-gpu -c "$WORK/sway.conf" >"$WORK/sway.log" 2>&1 &
SWAY_PID=$!

for _ in $(seq 1 100); do
    for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
        [ -S "$sock" ] && WAYLAND_DISPLAY="$(basename "$sock")" && break 2
    done
    kill -0 "$SWAY_PID" 2>/dev/null || break
    sleep 0.1
done
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    tail -20 "$WORK/sway.log" | sed 's/^/          /'
    fail "headless sway did not create a Wayland socket"
fi
export WAYLAND_DISPLAY
echo "  PASS  headless sway up on $WAYLAND_DISPLAY"

timeout -k 5s 60s quickshell -p "$REPO" >"$WORK/qs.log" 2>&1 &
QS_PID=$!

LOADED=0
for _ in $(seq 1 40); do
    if grep -q "Configuration Loaded" "$WORK/qs.log" 2>/dev/null; then
        LOADED=1
        break
    fi
    kill -0 "$QS_PID" 2>/dev/null || break
    sleep 0.5
done

# Let singletons/services finish their first tick before judging the log.
[ "$LOADED" -eq 1 ] && sleep 3

sed -i -e 's/\x1b\[[0-9;]*m//g' "$WORK/qs.log"

if [ "$LOADED" -ne 1 ]; then
    tail -30 "$WORK/qs.log" | sed 's/^/          /'
    fail "configuration did not load within 20s"
fi
kill -0 "$QS_PID" 2>/dev/null || { tail -30 "$WORK/qs.log" | sed 's/^/          /'; fail "quickshell died after loading"; }
echo "  PASS  configuration loaded and process alive"

# Load-time QML defects. These are never filtered, even on a Hyprland line.
FATAL="$(grep -E "Cannot assign|is not a type|Failed to load|Configuration failed|required property" "$WORK/qs.log" || true)"
if [ -n "$FATAL" ]; then
    echo "$FATAL" | head -20 | sed 's/^/          /'
    fail "QML load errors in quickshell log"
fi

# Other QML runtime errors, minus the noise a non-Hyprland CI session makes:
# Hyprland IPC/global shortcuts, D-Bus, tray/MPRIS/notification registration,
# and helper processes that are not installed on the runner.
PROBLEMS="$(grep -iE "error|TypeError|ReferenceError|is not defined|Unable to assign|recursive rearrange" "$WORK/qs.log" \
    | grep -viE "hyprland|wl_display|notification server|Registration will|Tray|MPRIS|dbus|placeholder screen|connection broke|event socket|ServerNotFoundError|PeerClosedError|Failed to start|No such file or directory" || true)"
if [ -n "$PROBLEMS" ]; then
    echo "$PROBLEMS" | head -20 | sed 's/^/          /'
    fail "QML diagnostics in quickshell log"
fi

echo "  PASS  no QML load errors"
echo "  headless-load: OK"

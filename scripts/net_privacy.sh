#!/usr/bin/env bash
# Cross-distro Protected DNS / Cloudflare WARP helper for zenith-shell.
# Uses Cloudflare WARP (`warp-cli`) when installed; otherwise manages
# systemd-resolved protected DNS (Quad9 + Cloudflare Security) on the active link.
set -uo pipefail

ACTION="${1:-status}"

json_out() {
    local backend="$1" active="$2" label="$3" detail="$4"
    printf '{"backend":"%s","active":%s,"label":"%s","detail":"%s"}\n' \
        "$backend" "$active" "$label" "${detail//\"/\\\"}"
}

default_iface() {
    ip route show default 2>/dev/null | awk 'NR==1{for(i=1;i<=NF;i++) if($i=="dev") print $(i+1)}'
}

run_priv() {
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
        "$@"
    elif command -v pkexec >/dev/null 2>&1; then
        pkexec "$@"
    else
        "$@"
    fi
}

warp_status() {
    local out active="false" detail="Disconnected"
    out="$(warp-cli status 2>/dev/null || true)"
    if printf '%s' "$out" | grep -qi "Status update: Connected"; then
        active="true"
        detail="Connected"
    elif printf '%s' "$out" | grep -qi "Connecting"; then
        active="true"
        detail="Connecting"
    fi
    json_out "warp" "$active" "WARP" "$detail"
}

resolved_status() {
    local iface="${1:-$(default_iface)}"
    if [ -z "$iface" ]; then
        json_out "resolved" "false" "DNS" "Offline"
        return
    fi
    local link_dns active="false" detail="ISP / Auto"
    link_dns="$(resolvectl dns "$iface" 2>/dev/null || true)"
    if printf '%s' "$link_dns" | grep -qE "9\.9\.9\.9|1\.1\.1\.2|149\.112\.112\.112|1\.0\.0\.2"; then
        active="true"
        detail="Quad9 + CF Security"
    else
        local cur
        cur="$(resolvectl status "$iface" 2>/dev/null | awk -F': *' '/Current DNS Server:/{print $2; exit}')"
        [ -n "$cur" ] && detail="$cur"
    fi
    json_out "resolved" "$active" "DNS" "$detail"
}

if command -v warp-cli >/dev/null 2>&1; then
    case "$ACTION" in
        status)
            warp_status
            ;;
        toggle)
            if warp-cli status 2>/dev/null | grep -qiE "Connected|Connecting"; then
                warp-cli disconnect >/dev/null 2>&1 || true
            else
                warp-cli connect >/dev/null 2>&1 || true
            fi
            sleep 0.25
            warp_status
            ;;
        warp-on)
            warp-cli connect >/dev/null 2>&1 || true
            warp_status
            ;;
        warp-off)
            warp-cli disconnect >/dev/null 2>&1 || true
            warp_status
            ;;
        *)
            warp_status
            ;;
    esac
    exit 0
fi

if command -v resolvectl >/dev/null 2>&1; then
    iface="$(default_iface)"
    case "$ACTION" in
        status)
            resolved_status "$iface"
            ;;
        toggle)
            if [ -n "$iface" ]; then
                if resolvectl dns "$iface" 2>/dev/null | grep -qE "9\.9\.9\.9|1\.1\.1\.2"; then
                    run_priv resolvectl revert "$iface" >/dev/null 2>&1 || true
                else
                    run_priv sh -c 'resolvectl dns "$1" 9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 1.1.1.2#security.cloudflare-dns.com 1.0.0.2#security.cloudflare-dns.com && resolvectl domain "$1" "~." && resolvectl dnsovertls "$1" opportunistic' _ "$iface" >/dev/null 2>&1 || true
                fi
            fi
            resolved_status "$iface"
            ;;
        dns-secure)
            if [ -n "$iface" ]; then
                run_priv sh -c 'resolvectl dns "$1" 9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 1.1.1.2#security.cloudflare-dns.com 1.0.0.2#security.cloudflare-dns.com && resolvectl domain "$1" "~." && resolvectl dnsovertls "$1" opportunistic' _ "$iface" >/dev/null 2>&1 || true
            fi
            resolved_status "$iface"
            ;;
        dns-auto)
            if [ -n "$iface" ]; then
                run_priv resolvectl revert "$iface" >/dev/null 2>&1 || true
            fi
            resolved_status "$iface"
            ;;
        *)
            resolved_status "$iface"
            ;;
    esac
    exit 0
fi

json_out "none" "false" "DNS" "Unavailable"
exit 0

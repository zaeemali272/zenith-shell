#!/usr/bin/env bash
set -euo pipefail

SUBCMD="${1:?missing zenithd subcommand}"
FALLBACK_PY="${2:?missing fallback script}"
shift 2

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_BIN="$SCRIPT_DIR/../zenithd/target/release/zenithd"

supports_subcmd() {
    "$1" --help 2>/dev/null | grep -qE "(^|[[:space:]])${SUBCMD}([[:space:]]|$)"
}

if [ -x "$LOCAL_BIN" ] && supports_subcmd "$LOCAL_BIN"; then
    exec "$LOCAL_BIN" "$SUBCMD" "$@"
fi

if command -v zenithd >/dev/null 2>&1; then
    PATH_BIN="$(command -v zenithd)"
    if supports_subcmd "$PATH_BIN"; then
        exec "$PATH_BIN" "$SUBCMD" "$@"
    fi
fi

exec python3 "$SCRIPT_DIR/$FALLBACK_PY" "$@"

#!/usr/bin/env bash
set -euo pipefail

SUBCMD="${1:?missing zenithd subcommand}"
FALLBACK_PY="${2:?missing fallback script}"
shift 2

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if command -v zenithd >/dev/null 2>&1; then
    exec zenithd "$SUBCMD" "$@"
elif [ -x "$SCRIPT_DIR/../zenithd/target/release/zenithd" ]; then
    exec "$SCRIPT_DIR/../zenithd/target/release/zenithd" "$SUBCMD" "$@"
fi

exec python3 "$SCRIPT_DIR/$FALLBACK_PY" "$@"

#!/usr/bin/env bash
# Narrow qmllint gate for CI.
#
# Full qmllint is unusable here (see tests/run.sh): Quickshell's types are
# registered by its runtime, so stock qmllint reports them all as unresolved.
# So run only the categories that are decidable from Qt/local types and that
# correspond to load-time failures:
#
#   missing-property        includes "Cannot assign to non-existent default
#                           property" -- e.g. bare Connections/Timer children
#                           inside a QtObject singleton, which broke the
#                           shell after PR #12 (fixed in 7570bd0).
#   incompatible-type       object/value assigned to an incompatible type.
#   non-list-property       multiple objects assigned to a non-list property.
#
# Syntax errors are always reported. Unresolved Quickshell types/imports are
# not enabled, so they cannot fail this step; tests/headless-load.sh covers
# the runtime side with the real Quickshell binary.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"

command -v qmllint >/dev/null 2>&1 || { echo "  FAIL  qmllint not available"; exit 1; }

mapfile -d '' QML_FILES < <(find . -path './.git' -prune -o -name '*.qml' -print0 | sort -z)
echo "  qmllint: ${#QML_FILES[@]} QML files"
[ "${#QML_FILES[@]}" -gt 0 ] || { echo "  FAIL  no QML files found"; exit 1; }

qmllint \
    --ignore-settings \
    --only-explicit-categories \
    --missing-property=error \
    --incompatible-type=error \
    --non-list-property=error \
    --max-warnings 0 \
    -I "$REPO" \
    "${QML_FILES[@]}"
STATUS=$?

if [ "$STATUS" -eq 0 ]; then
    echo "  PASS  qmllint (missing-property/incompatible-type/non-list-property)"
else
    echo "  FAIL  qmllint exited $STATUS"
fi
exit "$STATUS"

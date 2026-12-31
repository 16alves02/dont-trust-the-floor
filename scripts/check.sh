#!/bin/sh
# Reproducible local checks (CI alternative until workflows permission exists).
# Requires aftman-installed rojo + lune, or WAYFARER_TOOLS pointing at them.
set -e
cd "$(dirname "$0")/.."
LUNE="${LUNE:-lune}"; ROJO="${ROJO:-rojo}"; LUAU_COMPILE="${LUAU_COMPILE:-luau-compile}"
"$LUNE" run tests/run_tests.lua
for f in src/server/*.lua src/client/*.lua src/shared/*.lua; do "$LUAU_COMPILE" "$f" > /dev/null; done
"$ROJO" build default.project.json -o /tmp/wayfarer-check.rbxlx
echo "ALL CHECKS PASSED"

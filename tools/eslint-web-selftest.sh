#!/bin/sh
# Prove Bun lint accepts the existing browser scripts and rejects an
# undefined name with the no-undef rule. Install first:
#   bun install --cwd tools/eslint --frozen-lockfile --ignore-scripts

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONFIG="$REPO_ROOT/tools/eslint/eslint.config.js"

cd "$REPO_ROOT"
if ! command -v bun >/dev/null 2>&1 || ! bun --no-install -e '
    const pin = require("./tools/eslint/package.json").packageManager;
    if (pin !== "bun@" + Bun.version) throw Error("Expected " + pin);
'; then
    echo "FAIL: install the Bun version pinned in tools/eslint/package.json" >&2
    exit 1
fi
if [ ! -d tools/eslint/node_modules/@eslint/js ] || [ ! -d tools/eslint/node_modules/globals ]; then
    echo "FAIL: run bun install --cwd tools/eslint --frozen-lockfile --ignore-scripts" >&2
    exit 1
fi
if [ -e "$REPO_ROOT/src/webui_static/package.json" ] || [ -d "$REPO_ROOT/src/webui_static/node_modules" ]; then
    echo "FAIL: host dependencies must not live in src/webui_static/ (that tree is embedded)" >&2
    exit 1
fi

bun lint -c "$CONFIG" src/webui_static
echo "PASS: browser JavaScript matches the ESLint rules"

# Exit 1 is a reported rule error. Exit 0 means the name was allowed.
# Any other status is an Bun lint failure, not proof that the rule ran.
probe_status=0
probe_out="$(printf '%s\n' 'void notDeclared;' \
    | bun lint -c "$CONFIG" --stdin --stdin-filename src/webui_static/eslint-selftest-probe.js 2>&1)" || probe_status=$?
if [ "$probe_status" -ne 1 ] || ! printf '%s\n' "$probe_out" | grep -q 'no-undef'; then
    echo "FAIL: Bun lint did not reject an undefined name (exit ${probe_status})" >&2
    printf '%s\n' "$probe_out" >&2
    exit 1
fi
echo "PASS: Bun lint rejects an undefined name"

if ! printf '%s\n' 'const ready = true;' 'void ready;' \
    | bun lint -c "$CONFIG" --stdin --stdin-filename src/webui_static/eslint-selftest-ok.js
then
    echo "FAIL: Bun lint rejected an ordinary browser script" >&2
    exit 1
fi
echo "PASS: Bun lint accepts an ordinary browser script"
echo "Bun lint web self-test: PASS"

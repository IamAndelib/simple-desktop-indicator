#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Runs every automated test: the unit and view tests (tests/unit), the tests
# against a real nested KWin (tests/session), then the smoke test that loads
# the widget on a horizontal and a vertical panel. Real input goes through
# KWin as well (tests/input).
# Any warning from the widget's own files fails the run.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

qmltestrunner=/usr/lib64/qt6/bin/qmltestrunner
log=$(mktemp)
trap 'rm -f "$log"' EXIT

# Runs a test command, shows its summary, and fails if it failed or if the
# widget logged anything: QML errors name the file, console.* output starts
# with "qml:", and the D-Bus module warns under its own name.
run_checked() {
    local status=0
    "$@" > "$log" 2>&1 || status=$?
    grep -E "Totals|FAIL|Actual|Expected|Loc:" "$log" || true
    if grep -nE "contents/ui/[^ ]*:[0-9]+|qml: |org\.kde\.plasma\.workspace\.dbus:" "$log"; then
        echo "FAIL: warnings from the widget's QML (above)" >&2
        return 1
    fi
    return "$status"
}

# Plasma's "Add Widgets" greys out any widget whose API version is above the
# Plasma widget API (6.0 for all of Plasma 6), so this is never the Plasma
# release. The real minimum (6.8) is in the README and the Store listing.
if ! grep -q '"X-Plasma-API-Minimum-Version": "6.0"' package/metadata.json; then
    echo 'FAIL: package/metadata.json must say "X-Plasma-API-Minimum-Version": "6.0"' >&2
    exit 1
fi

# Unit and view tests need no screen.
run_checked env QT_QPA_PLATFORM=offscreen "$qmltestrunner" -input tests/unit

# Tests against a real nested KWin with two screens, with desktop
# wrap-around on and then off.
for wrap in true false; do
    run_checked env SDI_WRAP=$wrap scripts/dev-session.sh --outputs 2 -- \
        "$qmltestrunner" -input tests/session
done

# Real input through KWin, which Qt's test functions cannot imitate.
rm -rf build/input
mkdir -p build/input
run_checked env QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 SDI_WRAP=true scripts/dev-session.sh -- bash -c '
    python3 scripts/lib/fake-input.py "$1" & helper=$!
    trap "kill $helper 2>/dev/null || true" EXIT
    "$2" -input tests/input' input build/input "$qmltestrunner"

scripts/smoke-test.sh horizontal
scripts/smoke-test.sh vertical
# With one desktop the widget hides itself; that must not log anything either.
scripts/smoke-test.sh horizontal 1

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Loads the widget in a private test session for a few seconds and fails if
# Plasma logged any warning or error from the widget's own files.
#
# Usage: scripts/smoke-test.sh [formfactor [desktops]]
#   formfactor: horizontal (default) or vertical; desktops: 4 by default

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
formfactor=${1:-horizontal}
desktops=${2:-4}
log=$(mktemp)
trap 'rm -f "$log"' EXIT

applet_id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' \
    "$repo/package/metadata.json")

"$repo/scripts/dev-session.sh" --desktops "$desktops" -- \
    timeout 6 plasmoidviewer --applet "$applet_id" --formfactor "$formfactor" \
    > "$log" 2>&1 || true

# Plasma prefixes QML errors with the file's URL, so the widget's own errors
# name its install folder. console.* output has no file and starts "qml:";
# the widget never logs, so any such line is treated as a failure too.
if grep -nE "plasmoids/$applet_id/|^qml: " "$log"; then
    echo "FAIL: the widget logged warnings (above)" >&2
    exit 1
fi
if ! grep -q "Activating service name='org.kde.ActivityManager'" "$log"; then
    echo "FAIL: plasmoidviewer did not start; log follows" >&2
    cat "$log" >&2
    exit 1
fi
echo "smoke test ($formfactor, $desktops desktops): no warnings from the widget"

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Load, leak and idle test (takes about 15 minutes):
#  1. tests/load drives the real indicator in the nested KWin through 10,000
#     switches, 500 add/remove cycles, 200 settings changes, 1,500 tooltip
#     hovers, 2,000 switches in the Dots style and 600 windows opened and
#     closed, and fails if its memory keeps growing once warmed up;
#  2. the widget then sits idle in plasmoidviewer for 30 seconds while its
#     CPU time and memory are measured, and Pager the same way for comparison.
# Logs go to build/load/.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
mkdir -p build/load

applet_id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' \
    package/metadata.json)

echo "1/2 load test (about 15 minutes)"
status=0
# The test reads its own memory use from /proc/self/status.
QML_XHR_ALLOW_FILE_READ=1 scripts/dev-session.sh -- \
    /usr/lib64/qt6/bin/qmltestrunner -input tests/load > build/load/load.log 2>&1 || status=$?
grep -E "sample|result|Totals|FAIL|Actual|Expected|contents/ui" build/load/load.log || true
# Anything the widget logs would land in the user's journal on every switch.
if grep -qE "contents/ui/[^ ]*:[0-9]+|org\.kde\.plasma\.workspace\.dbus:" build/load/load.log; then
    echo "FAIL: the widget logged warnings under load (see build/load/load.log)" >&2
    status=1
fi

echo "2/2 idle test in plasmoidviewer, with Pager measured the same way for comparison"
: > build/load/idle.log
for applet in "$applet_id" org.kde.plasma.pager; do
    scripts/dev-session.sh -- bash -c '
        plasmoidviewer --applet "$1" > /dev/null 2>&1 &
        viewer=$!
        # CPU time used so far, in clock ticks (utime + stime), and memory in KiB.
        ticks() { awk "{ print \$14 + \$15 }" "/proc/$viewer/stat"; }
        rss() { awk "/VmRSS/ { print \$2 }" "/proc/$viewer/status"; }
        sleep 15
        t1=$(ticks) m1=$(rss)
        sleep 30
        t2=$(ticks) m2=$(rss)
        kill "$viewer"
        echo "idle $1: ticks=$((t2 - t1)) over 30s at $(getconf CLK_TCK)/s, rss ${m1} -> ${m2} KiB"
    ' idle "$applet" 2>/dev/null | grep "^idle" | tee -a build/load/idle.log
done

exit "$status"

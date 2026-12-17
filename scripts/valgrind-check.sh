#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Runs plasmoidviewer under valgrind's memcheck with this widget, then with
# Pager, and compares the memory each run definitely lost. Qt and Plasma lose
# some memory of their own at exit, so Pager is the baseline: the widget
# should not lose more than it does. Logs go to build/load/.
# Takes about 15 minutes.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
mkdir -p build/load

applet_id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' \
    package/metadata.json)

for applet in "$applet_id" org.kde.plasma.pager; do
    log="build/load/valgrind-$applet.log"
    # Software drawing and the QML interpreter keep GPU drivers and generated
    # code out of the report; no debug info is fetched from the network.
    # The viewer runs for 6 minutes (it starts slowly under valgrind), then
    # is stopped.
    DEBUGINFOD_URLS= QT_QUICK_BACKEND=software QV4_FORCE_INTERPRETER=1 \
        scripts/dev-session.sh -- timeout --signal=TERM 360 \
        valgrind --leak-check=full --show-leak-kinds=definite \
        --num-callers=30 --log-file="$repo/$log" \
        plasmoidviewer --applet "$applet" > /dev/null 2>&1 || true
    if ! grep -q "definitely lost:" "$log"; then
        echo "FAIL: $applet did not get far enough to report (see $log)" >&2
        exit 1
    fi
    echo "$applet: $(grep -m1 'definitely lost:' "$log" | sed 's/^==[0-9]*== *//')"
done

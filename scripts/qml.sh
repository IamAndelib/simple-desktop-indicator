#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Formats and lints the project's QML with Qt's own tools.
# (Prettier has no working QML support for Qt 6 syntax, so QML is handled here.)
#
# Usage: scripts/qml.sh format | check | lint

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

qt_bin=/usr/lib64/qt6/bin
mapfile -t files < <(find package tests -name '*.qml' | sort)

case "${1:-}" in
    format)
        "$qt_bin/qmlformat" --inplace "${files[@]}"
        ;;
    check)
        status=0
        for file in "${files[@]}"; do
            if ! "$qt_bin/qmlformat" "$file" | diff -q "$file" - > /dev/null; then
                echo "needs formatting: $file (run: npm run format)" >&2
                status=1
            fi
        done
        exit "$status"
        ;;
    lint)
        # Lint the widget's own files; tests are checked by running them.
        mapfile -t widget_files < <(find package -name '*.qml' | sort)
        "$qt_bin/qmllint" --max-warnings 0 "${widget_files[@]}"
        ;;
    *)
        echo "usage: $0 format | check | lint" >&2
        exit 2
        ;;
esac

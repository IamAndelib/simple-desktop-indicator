#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Saves pictures of every look (tests/gallery) in the light and dark Breeze
# colour schemes to build/screenshots/, for checking by eye.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
mkdir -p build/screenshots

for scheme in BreezeLight BreezeDark; do
    SDI_COLOR_SCHEME=$scheme scripts/dev-session.sh -- \
        /usr/lib64/qt6/bin/qmltestrunner -input tests/gallery
done
ls build/screenshots

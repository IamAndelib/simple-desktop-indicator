#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Builds build/simple-desktop-indicator-<version>.plasmoid, the file to
# upload to the KDE Store or install with kpackagetool6. Translations in
# po/ are compiled into the package's contents/locale, where Plasma finds them.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

read -r applet_id version < <(python3 -c '
import json, sys
plugin = json.load(open(sys.argv[1]))["KPlugin"]
print(plugin["Id"], plugin["Version"])' package/metadata.json)
output="build/simple-desktop-indicator-$version.plasmoid"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -r package/. "$stage/"

for translation in po/*.po; do
    [[ -e $translation ]] || continue
    language=$(basename "$translation" .po)
    folder="$stage/contents/locale/$language/LC_MESSAGES"
    mkdir -p "$folder"
    msgfmt --check --output-file="$folder/plasma_applet_$applet_id.mo" "$translation"
done

mkdir -p build
rm -f "$output"
# A .plasmoid is a zip with metadata.json at its top.
(cd "$stage" && zip -q -r -X "$repo/$output" .)
echo "$output"

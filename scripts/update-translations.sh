#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Extracts the widget's translatable strings into po/<domain>.pot and merges
# them into every translation in po/ (po/<language>.po).
# scripts/build-plasmoid.sh compiles the translations into the package.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

applet_id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' \
    package/metadata.json)
template="po/plasma_applet_$applet_id.pot"
mkdir -p po

mapfile -t sources < <(find package -name '*.qml' -o -name '*.mjs' | sort)
# KDE's i18n functions; QML is read as JavaScript, as KDE's own tools do.
# (vc-mtime lines are xgettext noise about the git worktree, not errors.)
xgettext --from-code=UTF-8 --language=JavaScript \
    --keyword=i18n:1 --keyword=i18nc:1c,2 --keyword=i18np:1,2 --keyword=i18ncp:1c,2,3 \
    --add-comments=TRANSLATORS --package-name="Simple Desktop Indicator" \
    --msgid-bugs-address="https://github.com/IamAndelib/simple-desktop-indicator/issues" \
    --output="$template" "${sources[@]}" 2> >(grep -v '^vc-mtime:' >&2)

for translation in po/*.po; do
    [[ -e $translation ]] || continue
    msgmerge --quiet --update --backup=none "$translation" "$template"
done
echo "$template: $(grep -c '^msgid' "$template") entries (including the header)"

#! /usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: CC0-1.0
#
# KDE's standard hook for extracting translatable strings ($XGETTEXT and
# $podir are set by KDE's tools); scripts/update-translations.sh does the
# same with plain xgettext.
$XGETTEXT `find package -name \*.qml -o -name \*.mjs` -o $podir/plasma_applet_io.github.iamandelib.simpledesktopindicator.pot

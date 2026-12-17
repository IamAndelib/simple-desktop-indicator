#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Second half of dev-session.sh, run inside the private D-Bus session.
# Starts a headless KWin, installs the widget, runs the command, cleans up.

set -euo pipefail

: "${SDI_REPO:?run scripts/dev-session.sh instead}"

applet_id=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' \
    "$SDI_REPO/package/metadata.json")

# Desktops are configured before KWin starts, so it comes up with them.
# SDI_WRAP sets "Navigation wraps around" (true by default, as in KWin).
cat > "$XDG_CONFIG_HOME/kwinrc" <<EOF
[Desktops]
Number=$SDI_DESKTOPS
Rows=1

[Windows]
RollOverDesktops=${SDI_WRAP:-true}
EOF

# Plain Breeze, so results don't depend on the container's default theme.
# SDI_COLOR_SCHEME picks the colours (BreezeLight by default, or BreezeDark).
# Choosing a colour scheme in System Settings copies its colours into
# kdeglobals; the scheme's name alone changes nothing.
scheme=${SDI_COLOR_SCHEME:-BreezeLight}
cat "/usr/share/color-schemes/$scheme.colors" > "$XDG_CONFIG_HOME/kdeglobals"
cat >> "$XDG_CONFIG_HOME/kdeglobals" <<EOF

[General]
ColorScheme=$scheme

[KDE]
LookAndFeelPackage=org.kde.breeze.desktop
EOF
cat > "$XDG_CONFIG_HOME/plasmarc" <<EOF
[Theme]
name=default
EOF

# Turn off the system's autostart programs in the test session: some, such as
# kaccess and xembedsniproxy, need X11, abort without it and leave crash dumps.
mkdir -p "$XDG_CONFIG_HOME/autostart"
for entry in /etc/xdg/autostart/*.desktop; do
    printf '[Desktop Entry]\nHidden=true\n' > "$XDG_CONFIG_HOME/autostart/${entry##*/}"
done

socket=sdi-wayland
kwin_wayland --virtual --no-lockscreen --socket "$socket" \
    --width 1280 --height 720 --output-count "$SDI_OUTPUTS" \
    > "$SDI_SESSION/kwin.log" 2>&1 &
kwin_pid=$!
trap 'kill "$kwin_pid" 2>/dev/null; wait "$kwin_pid" 2>/dev/null || true' EXIT

for _ in $(seq 100); do
    [ -S "$XDG_RUNTIME_DIR/$socket" ] && break
    sleep 0.1
done
if [ ! -S "$XDG_RUNTIME_DIR/$socket" ]; then
    echo "KWin did not start; see $SDI_SESSION/kwin.log" >&2
    exit 1
fi

export WAYLAND_DISPLAY=$socket
export QT_QPA_PLATFORM=wayland
export XDG_CURRENT_DESKTOP=KDE
export XDG_SESSION_TYPE=wayland
# Qt logs to the system journal when stderr is not a terminal; tests read stderr.
export QT_FORCE_STDERR_LOGGING=1

kpackagetool6 --type Plasma/Applet --install "$SDI_REPO/package" > /dev/null

if [ $# -eq 0 ]; then
    set -- plasmoidviewer --applet "$applet_id" --formfactor horizontal --location topedge
fi
"$@"

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Makes the README's pictures and GIFs in media/ from the real widget, in
# light and dark Breeze: tests/media drives it in a nested KWin, and KWin's
# own screenshot takes the tooltip, which is a window of its own.
# Run inside the dev distrobox.

set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"

frames=build/media
rm -rf "$frames"
mkdir -p "$frames" media

for scheme in BreezeLight BreezeDark; do
    # The test asks for the tooltip screenshot through files.
    # Wrapping on, so the scrolling GIF goes from the last desktop back to the first.
    QML_XHR_ALLOW_FILE_READ=1 QML_XHR_ALLOW_FILE_WRITE=1 SDI_COLOR_SCHEME=$scheme SDI_WRAP=true \
        scripts/dev-session.sh -- bash -c '
            set -euo pipefail
            # Plain greyscale text smoothing: colour fringes look wrong in pictures.
            mkdir -p "$XDG_CONFIG_HOME/fontconfig"
            printf "%s\n" "<?xml version=\"1.0\"?><fontconfig><match target=\"font\"><edit name=\"rgba\" mode=\"assign\"><const>none</const></edit></match></fontconfig>" \
                > "$XDG_CONFIG_HOME/fontconfig/fonts.conf"
            python3 scripts/lib/kwin-screenshot.py "$1" & watcher=$!
            trap '\''kill "$watcher" 2>/dev/null || true'\'' EXIT
            status=0
            /usr/lib64/qt6/bin/qmltestrunner -input tests/media || status=$?
            # The settings page again, in the control style Plasma gives it.
            # (Only there: that style dims the accent in the panel scenes.)
            QT_QUICK_CONTROLS_STYLE=org.kde.desktop /usr/lib64/qt6/bin/qmltestrunner \
                -input tests/media Media::test_5_settings || status=$?
            if ! kill -0 "$watcher" 2>/dev/null; then
                echo "The screenshot helper stopped early." >&2
                status=1
            fi
            exit "$status"' media "$frames"
done

# Turns "<theme>-<name>-<frame>-<milliseconds>.png" frames into a GIF that
# plays each frame for as long as it was really shown.
make_gif() {
    local theme=$1 name=$2 list="$frames/$1-$2.ffconcat"
    local previous="" previous_time=0 frame time
    echo "ffconcat version 1.0" > "$list"
    shopt -s nullglob
    for frame in "$frames/$theme-$name"-[0-9]*-[0-9]*.png; do
        time=${frame##*-}
        time=$((10#${time%.png}))
        if [[ -n $previous ]]; then
            printf "file '%s'\nduration %s\n" "${previous##*/}" \
                "$(awk -v ms=$((time - previous_time)) 'BEGIN { printf "%.3f", ms / 1000 }')" >> "$list"
        fi
        previous=$frame previous_time=$time
    done
    shopt -u nullglob
    if [[ -z $previous ]]; then
        echo "No frames for $theme-$name." >&2
        return 1
    fi
    printf "file '%s'\nduration 1.0\nfile '%s'\n" "${previous##*/}" "${previous##*/}" >> "$list"
    ffmpeg -loglevel error -y -f concat -i "$list" -fps_mode vfr \
        -vf "split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a" \
        -loop 0 "media/$name-$theme.gif"
}

for theme in light dark; do
    for still in styles sizes settings tooltip; do
        cp "$frames/$theme-$still.png" "media/$still-$theme.png"
    done
    for animation in scrolling hovering; do
        make_gif "$theme" "$animation"
    done
done
ls -l media

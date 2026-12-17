#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Runs a command inside a throwaway Plasma test session, so tests never touch
# the real desktop: a headless nested KWin, a private D-Bus session bus, and
# private config, data, cache and runtime folders under .dev/.
# The widget package is installed into that private data folder first.
#
# Usage: scripts/dev-session.sh [--outputs N] [--desktops N] [-- command ...]
#   --outputs N    virtual screens (default 1)
#   --desktops N   virtual desktops to create (default 4)
#   command        what to run (default: the widget in plasmoidviewer)
#
# Run it inside the `dev` distrobox; from the host it re-enters `dev` itself.
# Set SDI_KEEP_SESSION=1 to keep the session folder (KWin log, config) afterwards.

set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)

if [ ! -e /run/.containerenv ] && [ -z "${CONTAINER_ID:-}" ]; then
    exec distrobox enter dev -- "$repo/scripts/dev-session.sh" "$@"
fi

outputs=1
desktops=4
while [ $# -gt 0 ]; do
    case "$1" in
        --outputs) outputs=$2; shift 2 ;;
        --desktops) desktops=$2; shift 2 ;;
        --) shift; break ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

session=$(mktemp -d "$repo/.dev/session.XXXXXX" 2>/dev/null || {
    mkdir -p "$repo/.dev"
    mktemp -d "$repo/.dev/session.XXXXXX"
})
mkdir -p "$session"/{config,data,cache,state,runtime}
chmod 700 "$session/runtime"

export XDG_CONFIG_HOME="$session/config"
export XDG_DATA_HOME="$session/data"
export XDG_CACHE_HOME="$session/cache"
export XDG_STATE_HOME="$session/state"
export XDG_RUNTIME_DIR="$session/runtime"
export SDI_REPO="$repo" SDI_SESSION="$session" SDI_OUTPUTS="$outputs" SDI_DESKTOPS="$desktops"
export SDI_WRAP="${SDI_WRAP:-true}" SDI_COLOR_SCHEME="${SDI_COLOR_SCHEME:-BreezeLight}"

# Services that D-Bus starts on demand (portals, the activity manager, ...)
# outlive the bus. They inherit SDI_SESSION, so stop every process that
# carries this session's marker, and nothing else.
stop_session_processes() {
    local pids=() pid
    for pid in $(pgrep -u "$(id -u)"); do
        [ "$pid" = $$ ] && continue
        if { tr '\0' '\n' < "/proc/$pid/environ"; } 2>/dev/null | grep -qx "SDI_SESSION=$session"; then
            pids+=("$pid")
        fi
    done
    [ ${#pids[@]} -eq 0 ] && return
    kill "${pids[@]}" 2>/dev/null || true
    sleep 1
    kill -KILL "${pids[@]}" 2>/dev/null || true
}

finish() {
    stop_session_processes
    # Keep the session folder (logs, config) only when asked to.
    if [ -z "${SDI_KEEP_SESSION:-}" ]; then
        rm -rf "$session"
    fi
}
trap finish EXIT

echo "test session: $session" >&2
dbus-run-session -- "$repo/scripts/lib/session-inner.sh" "$@"

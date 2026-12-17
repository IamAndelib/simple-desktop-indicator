#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Answers screenshot requests from tests/media while it runs in the test
# session: for each "<name>@<x>,<y>@<token>.request" file in FOLDER, where x, y
# is the widget's top-left corner on screen, saves the area around the widget,
# taken with KWin's own screenshot service, as "<name>.png", then answers with
# "<name>@<x>,<y>@<token>.done". The token keeps an old answer from counting.
# Stops when it is killed.

import os
import subprocess
import sys
import threading
import time

import dbus

FOLDER = sys.argv[1]
# Room for the widget and the tooltip that opens below it.
WIDTH, HEIGHT = 420, 270


def capture_workspace():
    """The whole screen as raw RGBX bytes, with its width, height and stride."""
    bus = dbus.SessionBus()
    service = bus.get_object("org.kde.KWin", "/org/kde/KWin/ScreenShot2")
    screenshot = dbus.Interface(service, "org.kde.KWin.ScreenShot2")
    read_end, write_end = os.pipe()
    chunks = []

    def read_all():
        with os.fdopen(read_end, "rb") as pipe:
            chunks.append(pipe.read())

    reader = threading.Thread(target=read_all, daemon=True)
    reader.start()
    try:
        info = screenshot.CaptureWorkspace({"native-resolution": True}, dbus.types.UnixFd(write_end))
    finally:
        os.close(write_end)
    reader.join()
    return b"".join(chunks), int(info["width"]), int(info["height"]), int(info["stride"])


def answer(request):
    """Answers "<name>@<x>,<y>@<token>.request", where x, y is the widget's top-left corner."""
    stem = request.removesuffix(".request")
    name, corner, _token = stem.split("@")
    x, y = (int(value) for value in corner.split(","))
    pixels, width, height, stride = capture_workspace()
    # A stride wider than the image would need cropping per row; KWin sends none.
    assert stride == width * 4, "unexpected padding in KWin's screenshot"
    left, top = max(0, x - 140), max(0, y - 20)
    subprocess.run(
        ["magick", "-size", f"{width}x{height}", "-depth", "8", "rgba:-",
         "-alpha", "off", "-crop", f"{WIDTH}x{HEIGHT}+{left}+{top}", "+repage",
         os.path.join(FOLDER, name + ".png")],
        input=pixels, check=True)
    os.remove(os.path.join(FOLDER, request))
    # Written whole, then renamed, so the test never reads a half-written file.
    done = os.path.join(FOLDER, stem + ".done")
    with open(done + ".tmp", "w") as file:
        file.write("done\n")
    os.replace(done + ".tmp", done)


while True:
    for entry in os.listdir(FOLDER):
        if entry.endswith(".request"):
            answer(entry)
    time.sleep(0.2)

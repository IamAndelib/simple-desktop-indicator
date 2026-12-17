#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Andelib Taref Ababa
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Sends real Wayland input for tests/input while it runs in the test session.
# Qt's test functions hand events straight to the window, marked as coming
# from a mouse; real input goes through KWin and Qt's Wayland code, which
# label devices differently. This helper takes that real path, through
# KWin's fake-input protocol.
#
# For each "<action>@<x>,<y>,<amount>@<token>.request" file in FOLDER it moves
# the pointer to x, y on the screen, then for "wheel" scrolls by <amount>
# notches (positive is down), or for "click" clicks the left button <amount>
# times. It answers with "<same name>.done". Stops when killed.

import os
import subprocess
import sys
import time

FOLDER = sys.argv[1]
PROTOCOLS = os.path.join(FOLDER, "protocols")

# Python bindings for KWin's protocol, made on first use.
if not os.path.isdir(PROTOCOLS):
    subprocess.run(
        [sys.executable, "-m", "pywayland.scanner", "-o", PROTOCOLS,
         "-i", "/usr/share/wayland/wayland.xml",
         "/usr/share/plasma-wayland-protocols/fake-input.xml"],
        check=True, capture_output=True)
sys.path.insert(0, PROTOCOLS)

from pywayland.client import Display  # noqa: E402
from fake_input import OrgKdeKwinFakeInput  # noqa: E402

# One wheel notch: Wayland moves 15 units per notch, which Qt reports as 120.
NOTCH = 15.0
# The left button's Linux input code (BTN_LEFT), and Wayland's button states.
LEFT_BUTTON = 0x110
RELEASED, PRESSED = 0, 1

display = Display()
display.connect()
interfaces = {}


def on_global(registry, name, interface, version):
    interfaces[interface] = (name, version)


registry = display.get_registry()
registry.dispatcher["global"] = on_global
display.roundtrip()
name, version = interfaces["org_kde_kwin_fake_input"]
fake_input = registry.bind(name, OrgKdeKwinFakeInput, version)
fake_input.authenticate("Simple Desktop Indicator tests", "Scrolls over the widget")
display.roundtrip()


def answer(request):
    stem = request.removesuffix(".request")
    action, values, _token = stem.split("@")
    x, y, amount = values.split(",")
    amount = int(amount)
    fake_input.pointer_motion_absolute(float(x), float(y))
    display.roundtrip()
    time.sleep(0.2)
    for _ in range(abs(amount)):
        if action == "wheel":
            fake_input.axis(0, NOTCH if amount > 0 else -NOTCH)
        else:
            fake_input.button(LEFT_BUTTON, PRESSED)
            display.roundtrip()
            fake_input.button(LEFT_BUTTON, RELEASED)
        display.roundtrip()
        time.sleep(0.3)
    os.remove(os.path.join(FOLDER, request))
    done = os.path.join(FOLDER, stem + ".done")
    with open(done + ".tmp", "w") as file:
        file.write("done\n")
    os.replace(done + ".tmp", done)


while True:
    for entry in sorted(os.listdir(FOLDER)):
        if entry.endswith(".request"):
            answer(entry)
    time.sleep(0.05)

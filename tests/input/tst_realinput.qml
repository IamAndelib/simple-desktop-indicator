/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The indicator with real input from KWin, sent by scripts/lib/fake-input.py.
// Qt's own mouseWheel() marks every event as a mouse's, so it cannot catch
// a handler that ignores the devices Wayland really reports.

import QtQuick
import QtTest

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "RealInput"
    width: 600
    height: 200
    visible: true
    when: windowShown

    readonly property string folder: Qt.resolvedUrl("../../build/input/").toString().replace(
                                         "file://", "")

    Component {
        id: indicatorComponent

        Indicator {
            width: implicitWidth
            height: 44
            screenName: ""
            vertical: false
            indicatorStyle: 0
            circle: true
            markOccupied: true
            clickable: true
            scrollable: true
        }
    }

    // Stand in for KI18n, which Plasma provides at run time.
    function i18nc(context, text, ...args) {
        return args.reduce((result, arg, i) => result.replace("%" + (i + 1), arg), text);
    }
    function i18ncp(context, singular, plural, n) {
        return (n === 1 ? singular : plural).replace("%1", n);
    }

    function initTestCase() {
        // Full screen at the top left, so a point in the window is the same
        // point on the screen.
        testCase.Window.window.visibility = Window.FullScreen;
        testCase.Window.window.requestActivate();
        tryVerify(() => testCase.Window.active, 5000, "the test window is active");
    }

    // Has fake-input.py do `action` ("wheel" or "click") over the middle of `item`.
    function realInput(action, item, amount) {
        const point = item.mapToItem(null, item.width / 2, item.height / 2);
        const stem = `${folder}${action}@${Math.round(point.x)},${Math.round(point.y)},${amount}@
${Date.now()}`;
        const put = new XMLHttpRequest();
        put.open("PUT", `file://${stem}.request`, false);
        put.send("");
        tryVerify(() => {
            const get = new XMLHttpRequest();
            get.open("GET", `file://${stem}.done`, false);
            get.send();
            return get.responseText.length > 0;
        }, 10000, "scripts/lib/fake-input.py sent the input");
    }

    // The test window stays on the first desktop, so every scroll starts there.
    function test_realMouseWheelSwitchesDesktops() {
        const indicator = createTemporaryObject(indicatorComponent, testCase);
        verify(indicator);
        const desktops = indicator.desktops;
        tryVerify(() => desktops.count === 4 && desktops.currentIndex === 0);
        const over = findChild(indicator, "desktop-2");
        verify(over);

        realInput("wheel", over, 1);
        tryCompare(desktops, "currentIndex", 1);

        desktops.switchTo(0);
        tryCompare(desktops, "currentIndex", 0);
        // Up from the first desktop wraps to the last: scripts/test.sh turns wrapping on.
        realInput("wheel", over, -1);
        tryCompare(desktops, "currentIndex", 3);
        desktops.switchTo(0);
        tryCompare(desktops, "currentIndex", 0);
    }

    function test_realClickSwitchesDesktops() {
        const indicator = createTemporaryObject(indicatorComponent, testCase);
        verify(indicator);
        const desktops = indicator.desktops;
        tryVerify(() => desktops.count === 4 && desktops.currentIndex === 0);
        realInput("click", findChild(indicator, "desktop-3"), 1);
        tryCompare(desktops, "currentIndex", 2);
        desktops.switchTo(0);
        tryCompare(desktops, "currentIndex", 0);
    }
}

/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The whole indicator against a real nested KWin with 4 desktops: wheel
// and mouse events go in, real desktop switches come out.

import QtQuick
import QtTest

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "Indicator"
    width: 600
    height: 200
    visible: true
    when: windowShown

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
            clickable: false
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

    Component {
        id: windowComponent

        Window {
            title: "Probe <window>"
            width: 200
            height: 100
            visible: true
        }
    }

    function createIndicator(properties) {
        const indicator = createTemporaryObject(indicatorComponent, testCase, properties ?? {});
        verify(indicator);
        tryCompare(indicator.desktops, "count", 4);
        indicator.desktops.switchTo(0);
        tryCompare(indicator.desktops, "currentIndex", 0);
        waitForRendering(indicator);
        return indicator;
    }

    function cell(indicator, index) {
        const found = findChild(indicator, "desktop-" + (index + 1));
        verify(found);
        return found;
    }

    function test_scrollDownGoesToTheNextDesktop() {
        const indicator = createIndicator();
        mouseWheel(indicator, 5, 5, 0, -120);
        tryCompare(indicator.desktops, "currentIndex", 1);
        mouseWheel(indicator, 5, 5, 0, 120);
        tryCompare(indicator.desktops, "currentIndex", 0);
    }

    function test_quickNotchesEachMoveOneDesktop() {
        // A quick flick sends notches before KWin reports the first switch;
        // none may be lost. Sent over a desktop, not beside the numbers.
        const indicator = createIndicator();
        const over = cell(indicator, 0);
        mouseWheel(over, over.width / 2, over.height / 2, 0, -120);
        mouseWheel(over, over.width / 2, over.height / 2, 0, -120);
        tryCompare(indicator.desktops, "currentIndex", 2);
        mouseWheel(over, over.width / 2, over.height / 2, 0, 120);
        mouseWheel(over, over.width / 2, over.height / 2, 0, 120);
        tryCompare(indicator.desktops, "currentIndex", 0);
    }

    function test_scrollOverADesktopWorksWhenClickingIsOn() {
        const indicator = createIndicator({
                                              clickable: true
                                          });
        const over = cell(indicator, 1);
        mouseWheel(over, over.width / 2, over.height / 2, 0, -120);
        tryCompare(indicator.desktops, "currentIndex", 1);
    }

    function test_smallTouchpadScrollsAddUpToOneStep() {
        const indicator = createIndicator();
        for (let i = 0; i < 7; ++i) {
            mouseWheel(indicator, 5, 5, 0, -15);
        }
        wait(300);
        compare(indicator.desktops.currentIndex, 0);
        mouseWheel(indicator, 5, 5, 0, -15);
        tryCompare(indicator.desktops, "currentIndex", 1);
    }

    function test_scrollDoesNothingWhenScrollingIsOff() {
        const indicator = createIndicator({
                                              scrollable: false
                                          });
        mouseWheel(indicator, 5, 5, 0, -120);
        wait(300);
        compare(indicator.desktops.currentIndex, 0);
    }

    function test_clickSwitchesWhenClickingIsOn() {
        const indicator = createIndicator({
                                              clickable: true
                                          });
        mouseClick(cell(indicator, 2));
        tryCompare(indicator.desktops, "currentIndex", 2);
    }

    function test_clickDoesNothingWhenClickingIsOff() {
        const indicator = createIndicator({
                                              clickable: false
                                          });
        mouseClick(cell(indicator, 2));
        wait(300);
        compare(indicator.desktops.currentIndex, 0);
    }

    function test_dotsStyleAlsoSwitchesOnClick() {
        const indicator = createIndicator({
                                              indicatorStyle: 1,
                                              clickable: true
                                          });
        verify(findChild(indicator, "dot"));
        compare(findChild(indicator, "highlight"), null);
        mouseClick(cell(indicator, 3));
        tryCompare(indicator.desktops, "currentIndex", 3);
    }

    function test_changingStyleSwapsTheView() {
        const indicator = createIndicator();
        verify(findChild(indicator, "highlight"));
        indicator.indicatorStyle = 1;
        tryVerify(() => findChild(indicator, "dot") !== null);
        // The old view is destroyed on the next event loop pass.
        tryVerify(() => findChild(indicator, "highlight") === null);
    }

    function test_followsSwitchesMadeElsewhere() {
        const indicator = createIndicator();
        // As if the user pressed a keyboard shortcut: KWin switches by itself.
        indicator.desktops.switchTo(3);
        tryCompare(indicator.desktops, "currentIndex", 3);
        tryVerify(() => findChild(indicator, "highlight").x === cell(indicator, 3).mapToItem(
                            findChild(indicator, "highlight").parent, 0, 0).x);
    }

    function test_sizeFollowsTheView() {
        const indicator = createIndicator();
        verify(indicator.implicitWidth > 0);
        verify(indicator.implicitHeight > 0);
    }

    function test_tooltipListsTheDesktopsWindowsAsPagerDoes() {
        const indicator = createIndicator();
        // A top-level window: Plasma leaves child dialogs out of window lists.
        const probe = createTemporaryObject(windowComponent, null);
        verify(probe);
        const first = cell(indicator, 0);
        const second = cell(indicator, 1);
        const listed = "Probe &lt;window&gt;";
        const listedAsMinimized = "Minimized Window:<ul><li>" + listed;

        mouseMove(first);
        tryVerify(() => first.subText.includes(listed), 5000, "listed, escaped, for its desktop");
        compare(first.textFormat, Text.RichText);

        mouseMove(second);
        tryVerify(() => second.containsMouse);
        verify(!second.subText.includes(listed), "not listed for another desktop");

        mouseMove(first);
        tryVerify(() => first.subText.includes(listed), 5000);
        probe.showMinimized();
        tryVerify(() => first.subText.includes(listedAsMinimized), 5000,
        "moves while the tooltip is open");
    }

    function test_noWindowListWhenNotHovered() {
        const indicator = createIndicator();
        const probe = createTemporaryObject(windowComponent, null);
        verify(probe);
        const windows = findChild(cell(indicator, 0), "windowListLoader");
        verify(windows);
        mouseMove(cell(indicator, 0));
        tryVerify(() => windows.item !== null, 5000, "read while hovered");
        mouseMove(testCase, testCase.width - 1, testCase.height - 1);
        tryCompare(windows, "item", null);
        compare(cell(indicator, 0).subText, "");
        for (let i = 0; i < 4; ++i) {
            compare(findChild(cell(indicator, i), "windowListLoader").item, null,
                    "nothing reads the windows while no tooltip can show");
        }
    }
}

/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Which desktops have windows, against a real nested KWin with 4 desktops:
// real windows open, move, minimize and close, and the marks must follow.

import QtQuick
import QtTest

import org.kde.plasma.workspace.dbus as DBus

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "Occupied"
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

    Component {
        id: windowComponent

        Window {
            title: "Probe"
            width: 200
            height: 100
            visible: true
        }
    }

    property Indicator indicator

    // Stand in for KI18n, which Plasma provides at run time.
    function i18nc(context, text, ...args) {
        return args.reduce((result, arg, i) => result.replace("%" + (i + 1), arg), text);
    }
    function i18ncp(context, singular, plural, n) {
        return (n === 1 ? singular : plural).replace("%1", n);
    }

    // Every test starts on desktop 1 of 4, which the test's own window is on.
    function init() {
        indicator = createTemporaryObject(indicatorComponent, testCase);
        verify(indicator);
        tryCompare(indicator.desktops, "count", 4);
        switchTo(0);
        tryVerify(() => marked() === "1", 5000, "only the test's own window");
    }

    function switchTo(index) {
        indicator.desktops.switchTo(index);
        tryCompare(indicator.desktops, "currentIndex", index);
    }

    // The numbers of the desktops known to have windows, such as "1 3".
    function marked() {
        const ids = indicator.occupiedIds;
        return indicator.desktops.ids.map((id, i) => ids.includes(id) ? i + 1 : 0).filter(n => n > 0).join(
                    " ");
    }

    // Opens a window on the desktop at `index` and stays there.
    function openOn(index) {
        switchTo(index);
        const probe = createTemporaryObject(windowComponent, null);
        verify(probe);
        tryVerify(() => probe.active, 5000, "the new window is active");
        return probe;
    }

    // One of KWin's own keyboard shortcuts, which act on the active window.
    function press(shortcut) {
        const reply = DBus.SessionBus.asyncCall({
                                                    service: "org.kde.kglobalaccel",
                                                    path: "/component/kwin",
                                                    iface: "org.kde.kglobalaccel.Component",
                                                    member: "invokeShortcut",
                                                    arguments: [shortcut],
                                                    signature: "(s)"
                                                });
        tryCompare(reply, "isFinished", true);
        verify(!reply.isError, shortcut);
    }

    function test_marksADesktopWhileAWindowIsOnIt() {
        const probe = openOn(2);
        tryVerify(() => marked() === "1 3");
        const cell = findChild(indicator, "desktop-1");
        tryCompare(findChild(cell, "outline"), "opacity", 1);
        probe.close();
        tryVerify(() => marked() === "1");
    }

    function test_staysMarkedWhileMinimized() {
        const probe = openOn(1);
        tryVerify(() => marked() === "1 2");
        probe.showMinimized();
        wait(500);
        compare(marked(), "1 2");
    }

    function test_staysMarkedUntilTheLastWindowCloses() {
        const first = openOn(1);
        const second = openOn(1);
        tryVerify(() => marked() === "1 2");
        first.close();
        wait(500);
        compare(marked(), "1 2");
        second.close();
        tryVerify(() => marked() === "1");
    }

    function test_theMarkMovesWithTheWindow() {
        openOn(1);
        tryVerify(() => marked() === "1 2");
        press("Window to Desktop 4");
        tryVerify(() => marked() === "1 4", 5000);
    }

    function test_aWindowOnAllDesktopsMarksNone() {
        openOn(1);
        tryVerify(() => marked() === "1 2");
        press("Window On All Desktops");
        tryVerify(() => marked() === "1", 5000);
        press("Window On All Desktops");
        tryVerify(() => marked() === "1 2", 5000, "back on one desktop");
    }

    function test_marksSurviveDesktopsComingAndGoing() {
        openOn(1);
        tryVerify(() => marked() === "1 2");
        indicator.desktops.addDesktop();
        tryCompare(indicator.desktops, "count", 5);
        compare(marked(), "1 2");
        indicator.desktops.removeLastDesktop();
        tryCompare(indicator.desktops, "count", 4);
        compare(marked(), "1 2");
    }

    function test_marksDotsToo() {
        indicator.indicatorStyle = 1;
        openOn(2);
        switchTo(0);
        const dotOn = index => findChild(findChild(indicator, "desktop-" + (index + 1)), "dot");
        tryVerify(() => dotOn(2).height > dotOn(1).height * 2);
    }

    function test_unrelatedWindowChangesDoNotRedrawTheMarks() {
        // Titles change all the time, in browsers and terminals for example.
        const probe = openOn(1);
        tryVerify(() => marked() === "1 2");
        wait(300);
        let changes = 0;
        indicator.occupiedIdsChanged.connect(() => ++changes);
        for (let i = 0; i < 10; ++i) {
            probe.title = "Probe " + i;
            wait(20);
        }
        const windows = findChild(indicator, "occupiedLoader").item.windows;
        const titles = () => Array.from({
                                            length: windows.count
                                        }, (_, i) => windows.objectAt(i).model.display);
        tryVerify(() => titles().includes("Probe 9"), 5000, "the new titles arrived");
        compare(changes, 0);
    }

    function test_readsNoWindowsWhenMarkingIsOff() {
        const loader = findChild(indicator, "occupiedLoader");
        verify(loader.item !== null);
        indicator.markOccupied = false;
        tryCompare(loader, "item", null);
        compare(marked(), "");
        indicator.markOccupied = true;
        tryVerify(() => marked() === "1");
    }
}

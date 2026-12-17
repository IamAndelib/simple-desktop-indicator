/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Runs inside scripts/dev-session.sh against a real nested KWin that starts
// with 4 desktops, so every call here really switches, adds or removes desktops.

import QtQuick
import QtTest

import org.kde.plasma.workspace.dbus as DBus

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "DesktopState"
    when: desktopState.count > 0

    DesktopState {
        id: desktopState

        screenName: ""
    }

    Component {
        id: stateComponent

        DesktopState {}
    }

    // KWin's wrap setting as it was before a test changed it, or null.
    property var wrapToRestore: null

    function cleanup() {
        if (wrapToRestore !== null) {
            setKWinWrap(wrapToRestore);
            wrapToRestore = null;
        }
    }

    function init() {
        // Every test starts on desktop 1 of 4.
        while (desktopState.count < 4) {
            const before = desktopState.count;
            desktopState.addDesktop();
            tryCompare(desktopState, "count", before + 1);
        }
        desktopState.switchTo(0);
        tryCompare(desktopState, "currentIndex", 0);
    }

    function test_readsTheSession() {
        compare(desktopState.count, 4);
        compare(desktopState.names.length, 4);
        compare(desktopState.currentIndex, 0);
    }

    function test_followsSwitchesOnEachNamedScreen() {
        // On a panel the widget asks for its own screen's desktop by name.
        const screens = Qt.application.screens;
        verify(screens.length > 0);
        for (const screen of screens) {
            const onScreen = createTemporaryObject(stateComponent, testCase, {
                                                       screenName: screen.name
                                                   });
            verify(onScreen, screen.name);
            compare(onScreen.currentIndex, desktopState.currentIndex, screen.name);
            const target = (desktopState.currentIndex + 1) % desktopState.count;
            onScreen.switchTo(target);
            tryCompare(onScreen, "currentIndex", target);
        }
    }

    function test_currentIndexFollowsADesktopInsertedBeforeIt() {
        // Desktops can be added anywhere from System Settings; the current
        // one keeps its place in the list and the index moves with it.
        desktopState.switchTo(2);
        tryCompare(desktopState, "currentIndex", 2);
        const reply = DBus.SessionBus.asyncCall({
                                                    service: "org.kde.KWin",
                                                    path: "/VirtualDesktopManager",
                                                    iface: "org.kde.KWin.VirtualDesktopManager",
                                                    member: "createDesktop",
                                                    arguments: [0, ""],
                                                    signature: "(us)"
                                                });
        tryCompare(reply, "isFinished", true);
        tryCompare(desktopState, "count", 5);
        tryCompare(desktopState, "currentIndex", 3);
        desktopState.removeLastDesktop();
        tryCompare(desktopState, "count", 4);
    }

    function test_wrap_matchesKWinsSetting() {
        // test.sh runs this file with KWin's wrap setting on and then off.
        tryCompare(desktopState, "wrap", kwinWrap());
    }

    function test_step_followsAWrapSettingChangedWhileRunning() {
        // System Settings changes it while the widget runs.
        wrapToRestore = kwinWrap();
        desktopState.switchTo(3);
        tryCompare(desktopState, "currentIndex", 3);
        setKWinWrap(false);
        desktopState.step(1);
        wait(300);
        compare(desktopState.currentIndex, 3);
        setKWinWrap(true);
        desktopState.step(1);
        tryCompare(desktopState, "currentIndex", 0);
    }

    function kwinWrap() {
        const reply = DBus.SessionBus.asyncCall({
                                                    service: "org.kde.KWin",
                                                    path: "/VirtualDesktopManager",
                                                    iface: "org.freedesktop.DBus.Properties",
                                                    member: "Get",
                                                    arguments: ["org.kde.KWin.VirtualDesktopManager",
                                                        "navigationWrappingAround"],
                                                    signature: "(ss)"
                                                });
        tryCompare(reply, "isFinished", true);
        verify(!reply.isError, reply.error);
        return reply.value;
    }

    function setKWinWrap(value) {
        const reply = DBus.SessionBus.asyncCall({
                                                    service: "org.kde.KWin",
                                                    path: "/VirtualDesktopManager",
                                                    iface: "org.freedesktop.DBus.Properties",
                                                    member: "Set",
                                                    arguments: ["org.kde.KWin.VirtualDesktopManager",
                                                        "navigationWrappingAround", new DBus.variant(
                                                            value)],
                                                    signature: "(ssv)"
                                                });
        tryCompare(reply, "isFinished", true);
        verify(!reply.isError, reply.error);
    }

    function test_switchTo_changesTheCurrentDesktop() {
        desktopState.switchTo(2);
        tryCompare(desktopState, "currentIndex", 2);
    }

    function test_switchTo_ignoresIndexesOutOfRange() {
        desktopState.switchTo(-1);
        desktopState.switchTo(4);
        desktopState.switchTo(99);
        wait(300);
        compare(desktopState.currentIndex, 0);
    }

    function test_step_movesForwardAndBack() {
        desktopState.step(1);
        tryCompare(desktopState, "currentIndex", 1);
        desktopState.step(-1);
        tryCompare(desktopState, "currentIndex", 0);
    }

    function test_step_atTheLastDesktopFollowsTheWrapSetting() {
        desktopState.switchTo(3);
        tryCompare(desktopState, "currentIndex", 3);
        desktopState.step(1);
        if (desktopState.wrap) {
            tryCompare(desktopState, "currentIndex", 0);
        } else {
            wait(300);
            compare(desktopState.currentIndex, 3);
        }
    }

    function test_addAndRemove_changeTheCount() {
        desktopState.addDesktop();
        tryCompare(desktopState, "count", 5);
        compare(desktopState.names.length, 5);
        desktopState.removeLastDesktop();
        tryCompare(desktopState, "count", 4);
    }

    function test_removeLastDesktop_neverRemovesTheOnlyDesktop() {
        while (desktopState.count > 1) {
            const before = desktopState.count;
            desktopState.removeLastDesktop();
            tryCompare(desktopState, "count", before - 1);
        }
        desktopState.removeLastDesktop();
        wait(300);
        compare(desktopState.count, 1);
        compare(desktopState.currentIndex, 0);
    }

    function test_currentIndex_followsSwitchesMadeElsewhere() {
        // The keyboard shortcut path: KWin switches by itself.
        desktopState.switchTo(1);
        tryCompare(desktopState, "currentIndex", 1);
        // Removing desktops down to one also removes desktop 2, so KWin moves
        // us to the remaining desktop without the widget asking.
        for (let expected = 3; expected >= 1; --expected) {
            desktopState.removeLastDesktop();
            tryCompare(desktopState, "count", expected);
        }
        tryCompare(desktopState, "currentIndex", 0);
    }

    function test_removeLastDesktop_twiceBeforeKWinAnswersRemovesOne() {
        // A double click on "Remove" sends the same desktop twice; KWin
        // ignores the second request, so only one desktop goes.
        desktopState.removeLastDesktop();
        desktopState.removeLastDesktop();
        tryCompare(desktopState, "count", 3);
        wait(300);
        compare(desktopState.count, 3);
    }
}

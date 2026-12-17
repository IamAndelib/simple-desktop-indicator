/*
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The virtual desktops as the widget sees them, and the actions on them.
//
// Reading comes from Plasma's task manager library, the same source Pager
// uses. Its request functions cannot be called from QML, so changes go to
// KWin over D-Bus, the way Plasma's own task manager talks to KWin.

import QtQuick

import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager

import "Logic.mjs" as Logic

QtObject {
    id: desktopState

    /** The screen the widget is on, so per-screen desktops show the right one. */
    required property string screenName

    /** Number of virtual desktops. */
    readonly property int count: info.numberOfDesktops
    /** Index of the current desktop on this screen, or -1 while unknown. */
    readonly property int currentIndex: ids.indexOf(currentId)
    /** Desktop names, in desktop order ("Desktop 1"... unless renamed). */
    readonly property list<string> names: info.desktopNames
    /** Each desktop's id, as KWin knows it. */
    readonly property list<string> ids: info.desktopIds
    /**
    * System Settings' "Navigation wraps around", as KWin last reported it.
    * Read from KWin directly: Plasma's library never announces when its own
    * copy of this setting arrives, so a binding to it stays at the default.
    */
    property bool wrap: true

    // The desktop last asked for, until KWin reports being there (-1: none).
    // Scrolling steps on from it, so quick notches sent before KWin catches
    // up are not lost.
    property int requestedIndex: -1
    // Switches sent to KWin that it has not answered yet.
    property int switchesInFlight: 0
    // Where the widget is headed: the desktop last asked for, else the current one.
    readonly property int targetIndex: requestedIndex >= 0 ? requestedIndex : currentIndex

    // Set only by updateCurrentId(): the current desktop is per screen, and
    // the library tells us about changes through signals, not a property.
    property var currentId

    /** Switches to the desktop at `index`; does nothing for an index out of range. */
    function switchTo(index: int) {
        if (index < 0 || index >= count || index === targetIndex) {
            return;
        }
        requestedIndex = index;
        switchesInFlight++;
        // KWin numbers desktops from 1, and answers false if it did not switch.
        callKWin("/KWin", "org.kde.KWin", "setCurrentDesktop", [index + 1], "(i)", reply => {
            switchesInFlight--;
            if (!reply.value) {
                requestedIndex = -1;
            }
        }, () => {
            switchesInFlight--;
            requestedIndex = -1;
        });
    }

    /** Moves one desktop forward (+1) or back (-1), wrapping as System Settings says. */
    function step(direction: int) {
        // Ask first, so a setting changed a moment ago is already honoured.
        // KWin answers in order, so quick steps still build on each other.
        readWrapSetting(() => switchTo(Logic.stepTarget(targetIndex, count, direction, wrap)));
    }

    /** Adds a desktop at the end, as Pager's "Add Virtual Desktop" does. */
    function addDesktop() {
        callKWin("/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager", "createDesktop",
                 [count, ""], "(us)");
    }

    /** Removes the last desktop, as Pager does; the only desktop is never removed. */
    function removeLastDesktop() {
        if (count < 2) {
            return;
        }
        callKWin("/VirtualDesktopManager", "org.kde.KWin.VirtualDesktopManager", "removeDesktop",
                 [ids[count - 1]], "(s)");
    }

    /** Updates `wrap` from KWin, then calls `then` (if given), even if KWin did not answer. */
    function readWrapSetting(then: var) {
        callKWin("/VirtualDesktopManager", "org.freedesktop.DBus.Properties", "Get",
                 ["org.kde.KWin.VirtualDesktopManager", "navigationWrappingAround"], "(ss)", reply
                 => {
                     wrap = reply.value;
                     then?.();
                 }, () => then?.());
    }

    function callKWin(path: string, iface: string, member: string, args: var, signature: string, resolve:
                      var, reject: var) {
        DBus.SessionBus.asyncCall({
                                      service: "org.kde.KWin",
                                      path: path,
                                      iface: iface,
                                      member: member,
                                      arguments: args,
                                      signature: signature
                                  }, resolve, reject);
    }

    function updateCurrentId() {
        // Falls back to the session-wide current desktop when the screen is
        // unknown or desktops are not per screen.
        currentId = info.currentDesktopByScreenName(screenName);
    }

    onScreenNameChanged: updateCurrentId()
    onCurrentIndexChanged: {
        // KWin got where we asked, or something else switched desktops.
        if (currentIndex === requestedIndex || switchesInFlight === 0) {
            requestedIndex = -1;
        }
    }
    // Positions shift when desktops come and go; start again from KWin's.
    onCountChanged: requestedIndex = -1
    Component.onCompleted: {
        updateCurrentId();
        readWrapSetting();
    }

    readonly property TaskManager.VirtualDesktopInfo info: TaskManager.VirtualDesktopInfo {

        onCurrentDesktopChanged: desktopState.updateCurrentId()
        onDesktopIdsChanged: desktopState.updateCurrentId()
        onCurrentDesktopForScreenChanged: name => {
            if (name === desktopState.screenName) {
                desktopState.updateCurrentId();
            }
        }
    }
}

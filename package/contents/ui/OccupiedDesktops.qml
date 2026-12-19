/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Which desktops have windows: those whose tooltip would list one, minimized
// ones included, leaving out windows on all desktops. One list of windows
// serves every desktop, and it changes only when Plasma reports a change.

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.taskmanager as TaskManager

import "Logic.mjs" as Logic

QtObject {
    id: occupied

    /** The ids of the desktops that have windows, sorted. */
    readonly property list<string> ids: foundIds

    property list<string> foundIds: []

    // Many windows change at once when the list opens: rebuild once after them.
    function update() {
        Qt.callLater(rebuild);
    }

    function rebuild() {
        const found = new Set();
        for (let i = 0; i < occupied.windows.count; ++i) {
            const window = occupied.windows.objectAt(i) as WindowEntry;
            window?.desktops.forEach(id => found.add(id));
        }
        const sorted = [...found].sort();
        // Windows change far more often than the answer does.
        if (sorted.join() !== foundIds.join()) {
            foundIds = sorted;
        }
    }

    readonly property TaskManager.ActivityInfo activityInfo: TaskManager.ActivityInfo {}

    readonly property Instantiator windows: Instantiator {

        model: TaskManager.TasksModel {
            // One row per window; the order does not matter.
            groupMode: TaskManager.TasksModel.GroupDisabled
            sortMode: TaskManager.TasksModel.SortDisabled
        }

        delegate: WindowEntry {}

        onObjectAdded: occupied.update()
        onObjectRemoved: occupied.update()
    }

    // One window, with the desktops it marks.
    component WindowEntry: QtObject {
        required property var model

        readonly property list<string> desktops: Logic.desktopsOfWindow({
                                                                            IsWindow: model.IsWindow,
                                                                            SkipPager:
                                                                            model.SkipPager,
                                                                            IsOnAllVirtualDesktops:
                                                                            model.IsOnAllVirtualDesktops,
                                                                            VirtualDesktops:
                                                                            model.VirtualDesktops,
                                                                            Activities:
                                                                            model.Activities
                                                                        }, occupied.activityInfo.currentActivity)

        onDesktopsChanged: occupied.update()
    }
}

/*
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The windows on one desktop, as Pager lists them in its tooltip: those in
// the current activity that are shown in pagers, minimized ones apart.
// A desktop's tooltip creates this only while the pointer is over it.

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.taskmanager as TaskManager

import "Logic.mjs" as Logic

QtObject {
    id: list

    /** The desktop whose windows to list. */
    required property string desktopId
    /** The list as rich text for the tooltip, "" with no windows. */
    readonly property string text: Logic.windowListText(titles.visible, titles.minimized, i18ncp)

    // Rebuilt whenever a window comes, goes or changes, as Pager does.
    property var titles: ({
                              visible: [],
                              minimized: []
                          })

    // Many windows change at once when the list opens: rebuild once after them.
    function update() {
        Qt.callLater(rebuild);
    }

    function rebuild() {
        const visible = [];
        const minimized = [];
        for (let i = 0; i < list.windows.count; ++i) {
            const window = list.windows.objectAt(i) as WindowEntry;
            if (window?.shown) {
                (window.minimized ? minimized : visible).push(window.display);
            }
        }
        titles = {
            visible,
            minimized
        };
    }

    readonly property TaskManager.ActivityInfo activityInfo: TaskManager.ActivityInfo {}

    readonly property Instantiator windows: Instantiator {

        model: TaskManager.TasksModel {
            // One row per window, in the order the windows opened.
            groupMode: TaskManager.TasksModel.GroupDisabled
            sortMode: TaskManager.TasksModel.SortDisabled
            filterByVirtualDesktop: true
            virtualDesktop: list.desktopId
            filterByActivity: true
            activity: list.activityInfo.currentActivity
        }

        delegate: WindowEntry {}

        onObjectAdded: list.update()
        onObjectRemoved: list.update()
    }

    // One window, with what the list needs from it.
    component WindowEntry: QtObject {
        required property string display
        required property var model

        readonly property bool minimized: model.IsMinimized === true
        readonly property bool shown: Logic.isListed({
                                                         IsWindow: model.IsWindow,
                                                         SkipPager: model.SkipPager,
                                                         IsOnAllVirtualDesktops:
                                                         model.IsOnAllVirtualDesktops,
                                                         VirtualDesktops: model.VirtualDesktops,
                                                         Activities: model.Activities
                                                     }, list.desktopId,
                                                     list.activityInfo.currentActivity)

        onDisplayChanged: list.update()
        onMinimizedChanged: list.update()
        onShownChanged: list.update()
    }
}

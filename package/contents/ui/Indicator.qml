/*
SPDX-FileCopyrightText: 2012 Luís Gabriel Lima <lampih@gmail.com>
SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

// The whole indicator, without Plasma's applet wiring (main.qml does that):
// the desktops, the chosen style, and switching by scroll and click.

import QtQuick

import "Logic.mjs" as Logic

Item {
    id: indicator

    /** The screen the widget is on. */
    required property string screenName
    required property bool vertical
    /** 0: numbers, 1: dots (the order of "indicatorStyle" in main.xml). */
    required property int indicatorStyle
    /** Numbers style: circle (true) or squircle (false) highlight. */
    required property bool circle
    /** Whether to mark the other desktops that have windows. */
    required property bool markOccupied
    /** Whether clicking a desktop switches to it. */
    required property bool clickable
    /** Whether scrolling over the widget switches desktops. */
    required property bool scrollable

    /** The desktops and the actions on them, for main.qml's menu and visibility. */
    readonly property DesktopState desktops: desktopState
    /** The ids of the desktops that have windows; empty when they are not marked. */
    readonly property list<string> occupiedIds: (occupied.item as OccupiedDesktops)?.ids ?? []

    implicitWidth: (view.item as Item)?.implicitWidth ?? 0
    implicitHeight: (view.item as Item)?.implicitHeight ?? 0

    DesktopState {
        id: desktopState

        screenName: indicator.screenName
    }

    // The windows are watched only while desktops are marked for them.
    Loader {
        id: occupied

        objectName: "occupiedLoader"

        active: indicator.markOccupied
        sourceComponent: OccupiedDesktops {}
    }

    // Scrolling anywhere over the widget, as in Pager.
    WheelHandler {
        enabled: indicator.scrollable
        // Qt's default takes only devices it labels a mouse, and on Wayland
        // it labels none so: without this, scrolling does nothing.
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        // Wheel movement not yet large enough for a step.
        property int pendingDelta: 0

        onWheel: wheel => {
            const result = Logic.wheelSteps(pendingDelta, wheel.angleDelta.y || wheel.angleDelta.x);
            pendingDelta = result.remainder;
            // One desktop per event: KWin has not reported the first switch
            // yet, so further steps would aim at the same desktop anyway.
            if (result.steps !== 0) {
                desktopState.step(Math.sign(result.steps));
            }
        }
    }

    // Only the chosen style exists; the other one is not created at all.
    Loader {
        id: view

        anchors.fill: parent
        sourceComponent: indicator.indicatorStyle === 1 ? dotsComponent : numbersComponent
    }

    Component {
        id: numbersComponent

        NumbersView {
            count: desktopState.count
            currentIndex: desktopState.currentIndex
            names: desktopState.names
            ids: desktopState.ids
            occupiedIds: indicator.occupiedIds
            vertical: indicator.vertical
            circle: indicator.circle
            clickable: indicator.clickable
            onActivated: index => desktopState.switchTo(index)
        }
    }

    Component {
        id: dotsComponent

        DotsView {
            count: desktopState.count
            currentIndex: desktopState.currentIndex
            names: desktopState.names
            ids: desktopState.ids
            occupiedIds: indicator.occupiedIds
            vertical: indicator.vertical
            clickable: indicator.clickable
            onActivated: index => desktopState.switchTo(index)
        }
    }
}

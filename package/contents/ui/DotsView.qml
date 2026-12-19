/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

// The "Dots" style, after GNOME Shell's workspace indicator: one faint dot per
// desktop, and the current desktop stretched into an accent-coloured pill.
// Other desktops with windows are dots stretched across the panel instead, so
// that marking them never changes the widget's length.
// Proportions follow GNOME (js/ui/panel.js, WorkspaceDot); sizes follow the panel.

import QtQuick

import org.kde.kirigami as Kirigami

import "Logic.mjs" as Logic

Item {
    id: view

    required property int count
    /** Index of the current desktop, or -1 while unknown. */
    required property int currentIndex
    required property list<string> names
    /** Each desktop's id, for the window list in its tooltip; empty for none. */
    property list<string> ids: []
    /** The ids of the desktops that have windows, to mark them; empty to mark none. */
    property list<string> occupiedIds: []
    required property bool vertical
    required property bool clickable

    /** The user asked to switch to the desktop at `index`. */
    signal activated(int index)

    // The widget's thickness across the panel: what the panel gives it inside
    // its margins (28 px on Plasma's default 44 px panel with Breeze).
    readonly property real thickness: vertical ? width : height
    // 29% of that, growing and shrinking with the panel as panel icons do:
    // GNOME's 8 px dot on Plasma's default panel. At least 4 px.
    readonly property real baseDot: Math.max(4, Math.round(thickness * 0.29))
    readonly property int inactiveDot: Math.round(baseDot * 0.75)
    readonly property int pillLength: Math.round(baseDot * Logic.dotWidthMultiplier(count))
    // Each desktop's clickable area spans most of the panel's thickness.
    readonly property int cellDepth: Math.min(thickness, Math.max(Kirigami.Units.iconSizes.small,
                                                                  Math.round(thickness * 0.6)))

    // How far a desktop with windows stretches across the panel: 14 px on
    // Plasma's default one.
    readonly property int markedDepth: Math.min(cellDepth, Math.round(baseDot * 1.75))

    implicitWidth: cells.implicitWidth
    implicitHeight: cells.implicitHeight

    Grid {
        id: cells

        anchors.centerIn: parent
        rows: view.vertical ? -1 : 1
        columns: view.vertical ? 1 : -1

        Repeater {
            model: view.count

            delegate: DesktopCell {
                id: cell

                objectName: "desktop-" + (index + 1)
                name: view.names[index] ?? ""
                desktopId: view.ids[index] ?? ""
                clickable: view.clickable
                current: index === view.currentIndex
                marked: !current && view.occupiedIds.includes(desktopId)
                // The area grows with the dot, so neighbours slide aside as
                // the pill stretches; the spacing lives inside each area.
                width: view.vertical ? view.cellDepth : dot.width + Kirigami.Units.smallSpacing
                height: view.vertical ? dot.height + Kirigami.Units.smallSpacing : view.cellDepth

                onActivated: index => view.activated(index)

                Rectangle {
                    id: dot

                    readonly property real length: cell.current ? view.pillLength : view.inactiveDot
                    readonly property real depth: {
                        if (cell.current) {
                            return view.baseDot;
                        }
                        return cell.marked ? view.markedDepth : view.inactiveDot;
                    }

                    objectName: "dot"
                    anchors.centerIn: parent
                    width: view.vertical ? depth : length
                    height: view.vertical ? length : depth
                    radius: Math.min(width, height) / 2
                    // The current desktop's pill, and a dot under the pointer or with
                    // keyboard focus, take the accent; hovering changes no sizes.
                    color: cell.current || cell.showsHover ? Kirigami.Theme.highlightColor :
                                                             Qt.alpha(Kirigami.Theme.textColor, 0.5)

                    Behavior on width {
                        NumberAnimation {
                            duration: Kirigami.Units.longDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: Kirigami.Units.longDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Kirigami.Units.longDuration
                        }
                    }
                }
            }
        }
    }
}

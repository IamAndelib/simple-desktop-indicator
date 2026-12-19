/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

// The "Numbers" style: desktop numbers in a row (or a column on a vertical
// panel), with the current one on an accent-coloured circle or squircle that
// slides from desktop to desktop. Other desktops with windows are outlined in
// the same shape.

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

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
    /** true: circle highlight; false: squircle (rounded square). */
    required property bool circle
    required property bool clickable

    /** The user asked to switch to the desktop at `index`. */
    signal activated(int index)

    // The cell the highlight is on, set through moveHighlightTo() by the
    // cells themselves: a binding to the Repeater's itemAt() would miss the
    // cells being rebuilt when desktops are added or removed. Becomes null
    // by itself when that cell is destroyed.
    property Item highlightedCell: null

    // The widget's thickness across the panel: what the panel gives it inside
    // its margins (40 px on a 56 px panel with Breeze).
    readonly property real thickness: vertical ? width : height
    // How much of a cell's height the number takes.
    readonly property real numberShare: 0.55
    // The smallest cell that holds a number at the system font size.
    readonly property int roomForNumber: Math.ceil(Kirigami.Theme.defaultFont.pixelSize
                                                   / numberShare)
    // 85% of that, growing and shrinking with the panel as panel icons do.
    readonly property int preferredCell: Math.round(thickness * 0.85)
    // Never so small that the number drops below the system font size, unless
    // the panel itself is too thin for that.
    readonly property int cellSize: Math.min(thickness, Math.max(roomForNumber, preferredCell))
    // The system font size on thin panels; larger, with the cell, on thick ones.
    readonly property int fontSize: Math.min(Math.round(cellSize * numberShare), Math.max(
                                                 Kirigami.Theme.defaultFont.pixelSize, Math.round(
                                                     preferredCell * numberShare)))

    // The highlight's corners, and the outlines': a circle, or a squircle.
    readonly property real cornerRadius: circle ? cellSize / 2 : Math.round(cellSize * 0.3)

    implicitWidth: cells.implicitWidth
    implicitHeight: cells.implicitHeight

    // Slides the highlight to `cell` from the desktop it is showing, or puts
    // it straight there when nothing was showing or `cell` was just made.
    function moveHighlightTo(cell: Item, slide: bool) {
        highlight.animate = slide && highlight.visible;
        highlightedCell = cell;
    }

    Rectangle {
        id: highlight

        objectName: "highlight"

        // While the current desktop is unknown, hidden where it was.
        readonly property Item target: view.highlightedCell
        // Set by moveHighlightTo() for each move.
        property bool animate: false

        visible: target !== null && view.currentIndex >= 0
        x: cells.x + (target?.x ?? 0)
        y: cells.y + (target?.y ?? 0)
        width: target?.width ?? 0
        height: target?.height ?? 0
        radius: view.cornerRadius
        color: Kirigami.Theme.highlightColor

        Behavior on x {
            enabled: highlight.animate

            XAnimator {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on y {
            enabled: highlight.animate

            YAnimator {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }

        Behavior on width {
            enabled: highlight.animate

            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    Grid {
        id: cells

        anchors.centerIn: parent
        rows: view.vertical ? -1 : 1
        columns: view.vertical ? 1 : -1
        spacing: Kirigami.Units.smallSpacing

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
                // Two-digit numbers widen the cell instead of shrinking.
                width: Math.max(view.cellSize, label.implicitWidth + 2
                                * Kirigami.Units.smallSpacing)
                height: view.cellSize

                onActivated: index => view.activated(index)
                // Only ever claimed, never cleared: clearing first would send
                // the highlight to the corner for a moment on every switch.
                onCurrentChanged: {
                    if (current) {
                        view.moveHighlightTo(cell, true);
                    }
                }
                // A new cell (widget shown, desktops added or removed) is
                // still being laid out, so the highlight does not slide.
                Component.onCompleted: {
                    if (current) {
                        view.moveHighlightTo(cell, false);
                    }
                }

                Rectangle {
                    objectName: "outline"
                    anchors.fill: parent
                    radius: view.cornerRadius
                    color: "transparent"
                    // As grey as the dots of the other style; 1 px on
                    // Plasma's default panel, thicker on thick ones.
                    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.5)
                    border.width: Math.max(1, Math.round(view.cellSize / 24))
                    opacity: cell.marked ? 1 : 0

                    Behavior on opacity {
                        OpacityAnimator {
                            duration: Kirigami.Units.longDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                PlasmaComponents3.Label {
                    id: label

                    objectName: "label"
                    anchors.centerIn: parent
                    text: cell.index + 1
                    textFormat: Text.PlainText
                    font.pixelSize: view.fontSize
                    color: {
                        if (cell.current) {
                            return Kirigami.Theme.highlightedTextColor;
                        }
                        // Under the pointer or with keyboard focus: tinted with the accent.
                        if (cell.showsHover) {
                            return Kirigami.Theme.highlightColor;
                        }
                        return Qt.alpha(Kirigami.Theme.textColor, 0.7);
                    }
                }
            }
        }
    }
}

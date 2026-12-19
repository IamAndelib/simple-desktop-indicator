/*
SPDX-FileCopyrightText: 2012 Luís Gabriel Lima <lampih@gmail.com>
SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// One desktop in the widget: its tooltip, hover, click, keyboard and
// screen reader behaviour, as Pager's desktop items have. The views put
// the number or the dot inside it, and tint it while `showsHover`.

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.plasma.core as PlasmaCore

PlasmaCore.ToolTipArea {
    id: cell

    /** Position of this desktop, from 0. */
    required property int index
    /** The desktop's name ("Desktop N" unless renamed). */
    required property string name
    /** Whether clicking (and the keyboard) may switch to this desktop. */
    required property bool clickable
    /** Whether this is the current desktop. */
    required property bool current
    /** Whether to mark this desktop as having windows; the current one has its own look. */
    property bool marked: false
    /** The desktop's id; its windows are listed in the tooltip, as in Pager. */
    property string desktopId

    /** Whether the view should tint this desktop as hovered; as Pager, never the current one. */
    readonly property bool showsHover: clickable && !current && (containsMouse || activeFocus)

    /** The user asked to switch to this desktop. */
    signal activated(int index)

    mainText: name
    subText: (windowList.item as WindowList)?.text ?? ""
    textFormat: Text.RichText
    activeFocusOnTab: clickable

    // Pager's strings, so its translations apply.
    Accessible.name: name
    Accessible.description: clickable ? i18nc(
                                            "@info:tooltip %1 is the name of a virtual desktop or an activity",
                                            "Switch to %1", name) : ""
    Accessible.role: clickable ? Accessible.Button : Accessible.StaticText
    // As Qt's tab buttons say which tab is shown.
    Accessible.checkable: true
    Accessible.checked: current
    Accessible.onPressAction: {
        if (clickable) {
            activated(index);
        }
    }

    Keys.onPressed: event => {
        if (!clickable) {
            return;
        }
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Enter:
        case Qt.Key_Return:
        case Qt.Key_Select:
            cell.activated(cell.index);
            event.accepted = true;
            break;
        }
    }

    // The windows are read only while the pointer is here.
    Loader {
        id: windowList

        objectName: "windowListLoader"

        active: cell.containsMouse && cell.desktopId !== ""
        sourceComponent: WindowList {
            desktopId: cell.desktopId
        }
    }

    TapHandler {
        enabled: cell.clickable
        onTapped: cell.activated(cell.index)
    }
}

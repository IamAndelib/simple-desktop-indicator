/*
SPDX-FileCopyrightText: 2012 Luís Gabriel Lima <lampih@gmail.com>
SPDX-FileCopyrightText: 2016 Kai Uwe Broulik <kde@privat.broulik.de>
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Connects the indicator to Plasma: the user's settings, the panel's
// orientation and size, hiding with one desktop, and Pager's context menu.

import QtQuick
import QtQuick.Layouts

import org.kde.config as KConfig
import org.kde.kcmutils as KCM
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

// The settings in Plasmoid.configuration come from contents/config/main.xml
// at run time, which qmllint cannot see.
// qmllint disable missing-property

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool mayConfigureDesktops: KConfig.KAuthorized.authorize(
                                                     "kcm_kwin_virtualdesktops")

    // As Pager: hidden when there is nothing to switch between, unless the user wants it shown.
    Plasmoid.status: indicator.desktops.count > 1 || Plasmoid.configuration.showWithSingleDesktop
                     ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus

    // Exactly as long as the desktops need along the panel; the panel's full thickness across it.
    Layout.minimumWidth: vertical ? 1 : indicator.implicitWidth
    Layout.maximumWidth: vertical ? Infinity : indicator.implicitWidth
    Layout.minimumHeight: vertical ? indicator.implicitHeight : 1
    Layout.maximumHeight: vertical ? indicator.implicitHeight : Infinity
    Layout.fillWidth: vertical
    Layout.fillHeight: !vertical

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18nc("@action:inmenu widget context menu", "Add Virtual Desktop")
            icon.name: "list-add"
            visible: root.mayConfigureDesktops
            onTriggered: indicator.desktops.addDesktop()
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu widget context menu", "Remove Virtual Desktop")
            icon.name: "list-remove"
            visible: root.mayConfigureDesktops
            enabled: indicator.desktops.count > 1
            onTriggered: indicator.desktops.removeLastDesktop()
        },
        PlasmaCore.Action {
            text: i18nc("@action:inmenu widget context menu", "Configure Virtual Desktops…")
            visible: root.mayConfigureDesktops
            onTriggered: KCM.KCMLauncher.openSystemSettings("kcm_kwin_virtualdesktops")
        }
    ]

    Indicator {
        id: indicator

        anchors.fill: parent
        screenName: root.Screen.name
        vertical: root.vertical
        indicatorStyle: Plasmoid.configuration.indicatorStyle
        circle: Plasmoid.configuration.highlightShape === 0
        markOccupied: Plasmoid.configuration.markDesktopsWithWindows
        clickable: Plasmoid.configuration.clickToSwitch
        scrollable: Plasmoid.configuration.scrollToSwitch
    }
}

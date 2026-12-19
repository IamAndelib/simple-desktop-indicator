/*
SPDX-FileCopyrightText: 2013 David Edmundson <davidedmundson@kde.org>
SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The widget's settings page. Plasma's settings dialog fills in each cfg_
// property from contents/config/main.xml and saves it back on Apply.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    /** 0: numbers, 1: dots. */
    property int cfg_indicatorStyle
    /** 0: circle, 1: squircle. */
    property int cfg_highlightShape
    property alias cfg_markDesktopsWithWindows: markCheck.checked
    property alias cfg_clickToSwitch: clickCheck.checked
    property alias cfg_scrollToSwitch: scrollCheck.checked
    property alias cfg_showWithSingleDesktop: singleDesktopCheck.checked

    Kirigami.FormLayout {
        QQC2.ButtonGroup {
            id: styleGroup
        }

        QQC2.RadioButton {
            objectName: "numbersRadio"
            Kirigami.FormData.label: i18nc("@title:group prefix for radio button group", "Style:")
            QQC2.ButtonGroup.group: styleGroup
            text: i18nc("@option:radio indicator style", "Numbers")
            checked: page.cfg_indicatorStyle === 0
            onToggled: if (checked)
                           page.cfg_indicatorStyle = 0
        }

        QQC2.RadioButton {
            objectName: "dotsRadio"
            QQC2.ButtonGroup.group: styleGroup
            text: i18nc("@option:radio indicator style", "Dots")
            checked: page.cfg_indicatorStyle === 1
            onToggled: if (checked)
                           page.cfg_indicatorStyle = 1
        }

        QQC2.ButtonGroup {
            id: shapeGroup
        }

        QQC2.RadioButton {
            objectName: "circleRadio"
            Kirigami.FormData.label: i18nc("@title:group prefix for radio button group",
                                           "Highlight shape:")
            QQC2.ButtonGroup.group: shapeGroup
            enabled: page.cfg_indicatorStyle === 0
            text: i18nc("@option:radio highlight shape", "Circle")
            checked: page.cfg_highlightShape === 0
            onToggled: if (checked)
                           page.cfg_highlightShape = 0
        }

        QQC2.RadioButton {
            objectName: "squircleRadio"
            QQC2.ButtonGroup.group: shapeGroup
            enabled: page.cfg_indicatorStyle === 0
            text: i18nc("@option:radio highlight shape", "Squircle")
            checked: page.cfg_highlightShape === 1
            onToggled: if (checked)
                           page.cfg_highlightShape = 1
        }

        QQC2.Label {
            objectName: "shapeNote"
            visible: page.cfg_indicatorStyle === 1
            text: i18nc("@info", "Dots always show the current desktop as a pill.")
            textFormat: Text.PlainText
            font: Kirigami.Theme.smallFont
        }

        QQC2.CheckBox {
            id: markCheck

            objectName: "markCheck"
            Kirigami.FormData.label: i18nc("@title:group prefix for checkbox",
                                           "Desktops with windows:")
            text: i18nc("@option:check", "Mark them")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: clickCheck

            objectName: "clickCheck"
            Kirigami.FormData.label: i18nc("@title:group prefix for checkbox",
                                           "Clicking a desktop:")
            text: i18nc("@option:check", "Switches to that desktop")
        }

        QQC2.CheckBox {
            id: scrollCheck

            objectName: "scrollCheck"
            Kirigami.FormData.label: i18nc("@title:group prefix for checkbox", "Scrolling over it:")
            text: i18nc("@option:check", "Switches desktops")
        }

        QQC2.CheckBox {
            id: singleDesktopCheck

            objectName: "singleDesktopCheck"
            Kirigami.FormData.label: i18nc("@title:group prefix for checkbox",
                                           "With only one desktop:")
            text: i18nc("@option:check", "Show the widget anyway")
        }

        // There is no wrap-around setting here on purpose: scrolling wraps
        // exactly when System Settings says, like the keyboard shortcuts.
        QQC2.Button {
            objectName: "wrapRow"
            Kirigami.FormData.label: i18nc("@label", "Wrap around:")
            visible: scrollCheck.checked
            icon.name: "preferences-virtual-desktops"
            text: i18nc("@action:button", "Configure Virtual Desktops…")
            onClicked: KCM.KCMLauncher.openSystemSettings("kcm_kwin_virtualdesktops")
        }

        QQC2.Label {
            visible: scrollCheck.checked
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            text: i18nc("@info",
                        "Scrolling past the last desktop follows the “Navigation wraps around” setting in System Settings.")
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        Kirigami.UrlButton {
            objectName: "kofiLink"
            Kirigami.FormData.label: i18nc("@label", "Like the widget?")
            text: i18nc("@action:button", "Support it on Ko-fi")
            url: "https://ko-fi.com/iamandelib"
        }
    }
}

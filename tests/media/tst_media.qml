/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The pictures and animation frames for the README, made from the real widget
// on Plasma's own panel background in a nested KWin, with real desktop
// switches. Run it with scripts/media.sh, which turns the frames into GIFs.
// Each frame's file name carries the time it was taken, so the GIFs play at
// the speed the animations really ran.

import QtQuick
import QtQuick.Shapes
import QtTest

import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.components as PlasmaComponents3

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "Media"
    width: 760
    height: 420
    visible: true
    when: windowShown

    readonly property bool dark: Kirigami.Theme.textColor.hslLightness > 0.5
    readonly property string theme: dark ? "dark" : "light"
    readonly property string folder: Qt.resolvedUrl("../../build/media/").toString().replace(
                                         "file://", "")
    // What the panel gives its widgets inside its margins: a 48 px panel.
    readonly property int thickness: 32

    // Adds and removes desktops in KWin, and switches between them.
    DesktopState {
        id: desktops

        screenName: ""
    }

    // Stand in for KI18n, which Plasma provides at run time.
    function i18nc(context, text, ...args) {
        return args.reduce((result, arg, i) => result.replace("%" + (i + 1), arg), text);
    }
    function i18ncp(context, singular, plural, n) {
        return (n === 1 ? singular : plural).replace("%1", n);
    }

    // A desktop backdrop, so panels look as they do on a screen.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: testCase.dark ? "#2e3a46" : "#c6d6e4"
            }
            GradientStop {
                position: 1
                color: testCase.dark ? "#1c2128" : "#e8eef3"
            }
        }
    }

    component Panel: KSvg.FrameSvgItem {
        id: panel

        property int style: 0
        property bool circle: true
        property bool clickable: false
        property bool vertical: false
        property int thickness: testCase.thickness
        readonly property Indicator indicator: indicator

        imagePath: "widgets/panel-background"
        width: (vertical ? thickness : indicator.implicitWidth) + margins.left + margins.right
        height: (vertical ? indicator.implicitHeight : thickness) + margins.top + margins.bottom

        Indicator {
            id: indicator

            x: panel.margins.left
            y: panel.margins.top
            width: panel.vertical ? panel.thickness : implicitWidth
            height: panel.vertical ? implicitHeight : panel.thickness
            screenName: ""
            vertical: panel.vertical
            indicatorStyle: panel.style
            circle: panel.circle
            markOccupied: true
            clickable: panel.clickable
            scrollable: true
        }
    }

    component Caption: PlasmaComponents3.Label {
        font.bold: true
        color: testCase.dark ? "#fcfcfc" : "#232629"
    }

    // A plain arrow pointer, drawn because screen grabs leave the real one out.
    component Pointer: Shape {
        width: 14
        height: 21
        z: 10
        visible: false
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "white"
            strokeColor: "black"
            strokeWidth: 1.2
            joinStyle: ShapePath.RoundJoin
            startX: 0
            startY: 0
            PathLine {
                x: 0
                y: 17
            }
            PathLine {
                x: 4.5
                y: 13
            }
            PathLine {
                x: 7.5
                y: 20
            }
            PathLine {
                x: 10.5
                y: 18.6
            }
            PathLine {
                x: 7.6
                y: 12
            }
            PathLine {
                x: 13
                y: 12
            }
            PathLine {
                x: 0
                y: 0
            }
        }
    }

    // ----- Scenes: only one is shown at a time. -----

    Item {
        id: stylesScene

        visible: false
        anchors.fill: parent

        Row {
            id: styles

            anchors.centerIn: parent
            spacing: 36
            padding: 24

            Column {
                spacing: 18

                Repeater {
                    model: [
                        {
                            title: "Numbers, circle",
                            style: 0,
                            circle: true
                        },
                        {
                            title: "Numbers, squircle",
                            style: 0,
                            circle: false
                        },
                        {
                            title: "Dots",
                            style: 1,
                            circle: true
                        }
                    ]

                    delegate: Column {
                        id: look

                        required property var modelData

                        spacing: 6

                        Caption {
                            text: look.modelData.title
                        }
                        Panel {
                            style: look.modelData.style
                            circle: look.modelData.circle
                        }
                    }
                }
            }

            Column {
                spacing: 6

                Caption {
                    text: "Vertical panels"
                }
                Row {
                    spacing: 14

                    Panel {
                        vertical: true
                    }
                    Panel {
                        vertical: true
                        circle: false
                    }
                    Panel {
                        vertical: true
                        style: 1
                    }
                }
            }
        }
    }

    Item {
        id: switchScene

        visible: false
        anchors.fill: parent

        Column {
            id: switching

            anchors.centerIn: parent
            spacing: 14
            padding: 20

            Caption {
                text: "Scrolling over the widget switches desktops"
            }
            Panel {
                id: scrollNumbers
            }
            Panel {
                circle: false
            }
            Panel {
                style: 1
            }
        }

        Pointer {
            id: scrollPointer
        }
    }

    Item {
        id: hoverScene

        visible: false
        anchors.fill: parent

        Column {
            id: hovering

            anchors.centerIn: parent
            spacing: 14
            padding: 20

            Caption {
                text: "With “Clicking a desktop” on: hover, then click"
            }
            Panel {
                id: hoverNumbers

                clickable: true
            }
            Panel {
                id: hoverDots

                style: 1
                clickable: true
            }
        }

        Pointer {
            id: hoverPointer
        }
    }

    Item {
        id: sizesScene

        visible: false
        anchors.fill: parent

        Column {
            id: sizes

            anchors.centerIn: parent
            spacing: 10
            padding: 20

            Caption {
                text: "Grows and shrinks with the panel"
            }
            Repeater {
                // Panel sizes; Breeze keeps 8 px of panel margin on each side.
                model: [32, 40, 44, 56, 64, 80]

                delegate: Row {
                    id: sizeRow

                    required property int modelData

                    spacing: 14

                    PlasmaComponents3.Label {
                        width: 56
                        height: numbersPanel.height
                        verticalAlignment: Text.AlignVCenter
                        text: sizeRow.modelData + " px"
                        color: testCase.dark ? "#fcfcfc" : "#232629"
                    }
                    Panel {
                        id: numbersPanel

                        thickness: sizeRow.modelData - 16
                    }
                    Panel {
                        style: 1
                        thickness: sizeRow.modelData - 16
                    }
                }
            }
        }
    }

    Item {
        id: tooltipScene

        visible: false
        anchors.fill: parent

        Panel {
            id: tooltipPanel

            x: 200
            y: 20
            thickness: 40
        }
    }

    Item {
        id: settingsScene

        visible: false
        anchors.fill: parent

        Rectangle {
            id: settingsWindow

            anchors.centerIn: parent
            width: 620
            height: (settingsPage.item?.implicitHeight ?? 400) + 40
            color: Kirigami.Theme.backgroundColor
            radius: 6

            Loader {
                id: settingsPage

                anchors.fill: parent
                anchors.margins: 20
                Component.onCompleted: setSource("../../package/contents/ui/configGeneral.qml", {
                                                     cfg_indicatorStyle: 0,
                                                     cfg_highlightShape: 0,
                                                     cfg_markDesktopsWithWindows: true,
                                                     cfg_clickToSwitch: true,
                                                     cfg_scrollToSwitch: true,
                                                     cfg_showWithSingleDesktop: false
                                                 })
            }
        }
    }

    Component {
        id: windowComponent

        Window {
            width: 300
            height: 160
            visible: true
        }
    }

    // ----- Helpers -----

    function setDesktopCount(count) {
        while (desktops.count < count) {
            const before = desktops.count;
            desktops.addDesktop();
            tryVerify(() => desktops.count === before + 1, 5000);
        }
        while (desktops.count > count) {
            const before = desktops.count;
            desktops.removeLastDesktop();
            tryVerify(() => desktops.count === before - 1, 5000);
        }
    }

    function show(scene) {
        for (const each of [stylesScene, switchScene, hoverScene, sizesScene, tooltipScene,
                            settingsScene]) {
            each.visible = each === scene;
        }
        // Long enough for every animation to settle.
        wait(Kirigami.Units.longDuration * 4);
    }

    function save(item, name) {
        grabImage(item).save(`${folder}${theme}-${name}.png`);
    }

    // Records `item` for `milliseconds`, naming each frame by when it was taken.
    function record(item, name, milliseconds, counter) {
        const start = counter.start;
        const end = Date.now() + milliseconds;
        while (Date.now() < end) {
            const elapsed = String(Date.now() - start).padStart(6, "0");
            const index = String(counter.frames++).padStart(4, "0");
            grabImage(item).save(`${folder}${theme}-${name}-${index}-${elapsed}.png`);
            wait(15);
        }
    }

    function pointTo(pointer, target, dx, dy) {
        const point = target.mapToItem(pointer.parent, dx ?? target.width / 2, dy ?? target.height
                                       / 2);
        pointer.x = point.x;
        pointer.y = point.y;
        pointer.visible = true;
    }

    function cellOf(panel, index) {
        return findChild(panel.indicator, "desktop-" + (index + 1));
    }

    function switchTo(index) {
        desktops.switchTo(index);
        tryCompare(desktops, "currentIndex", index);
    }

    // Kirigami dims the accent in inactive windows; a panel always shows it in full.
    function activate() {
        testCase.Window.window.requestActivate();
        tryVerify(() => testCase.Window.active, 5000, "the test window is active");
    }

    function initTestCase() {
        // It is listed in the tooltip, like any window on the desktop.
        testCase.Window.window.title = "Kate — notes.md";
        activate();
    }

    // Five desktops, the second one current; done once, for the scenes that show desktops.
    property bool desktopsReady: false
    // Held here, or it would be garbage collected, and closed, between two pictures.
    property Window fourthDesktopsWindow: null

    function prepareDesktops() {
        if (desktopsReady) {
            return;
        }
        tryVerify(() => desktops.currentIndex >= 0, 5000, "the current desktop is known");
        setDesktopCount(5);
        // The first desktop has this test's window; give the fourth one too.
        switchTo(3);
        fourthDesktopsWindow = windowComponent.createObject(null, {
                                                                title: "Firefox"
                                                            });
        verify(fourthDesktopsWindow);
        tryVerify(() => fourthDesktopsWindow.active, 5000, "it is open before leaving its desktop");
        switchTo(1);
        desktopsReady = true;
    }

    // ----- The pictures -----

    function test_1_styles() {
        prepareDesktops();
        show(stylesScene);
        save(styles, "styles");
    }

    function test_2_sizes() {
        prepareDesktops();
        show(sizesScene);
        save(sizes, "sizes");
    }

    function test_3_scrolling() {
        prepareDesktops();
        show(switchScene);
        switchTo(0);
        wait(300);
        const counter = {
            start: Date.now(),
            frames: 0
        };
        pointTo(scrollPointer, scrollNumbers.indicator, scrollNumbers.indicator.width * 0.62);
        record(switching, "scrolling", 500, counter);
        // Down four notches, then on past the last desktop back to the first.
        for (let i = 0; i < 5; ++i) {
            mouseWheel(scrollNumbers.indicator, scrollNumbers.indicator.width * 0.62,
                       scrollNumbers.indicator.height / 2, 0, -120);
            record(switching, "scrolling", 650, counter);
        }
        record(switching, "scrolling", 400, counter);
        scrollPointer.visible = false;
    }

    function test_4_hovering() {
        prepareDesktops();
        show(hoverScene);
        switchTo(0);
        wait(300);
        const counter = {
            start: Date.now(),
            frames: 0
        };
        for (const panel of [hoverNumbers, hoverDots]) {
            for (const index of [1, 2, 3]) {
                const cell = cellOf(panel, index);
                // The tip low and to the right, so the tinted number shows.
                pointTo(hoverPointer, cell, cell.width * 0.8, cell.height * 0.8);
                mouseMove(cell);
                record(hovering, "hovering", 380, counter);
            }
            mouseClick(cellOf(panel, 3));
            record(hovering, "hovering", 700, counter);
            switchTo(0);
            record(hovering, "hovering", 300, counter);
        }
        hoverPointer.visible = false;
        mouseMove(testCase, 1, 1);
    }

    function test_5_settings() {
        show(settingsScene);
        save(settingsWindow, "settings");
    }

    // The tooltip is a window of its own, so scripts/media.sh takes it with
    // KWin's screenshot: this writes a request file and waits for the answer.
    function test_6_tooltip() {
        prepareDesktops();
        const windows = [];
        for (const title of ["Konsole — ~/Projects", "Dolphin — Home", "Firefox — KDE Store"]) {
            windows.push(createTemporaryObject(windowComponent, null, {
                                                   title: title
                                               }));
        }
        const minimized = createTemporaryObject(windowComponent, null, {
                                                    title: "Elisa — Music"
                                                });
        minimized.showMinimized();
        // Full screen at the top left, so positions in the window are on the screen too.
        testCase.Window.window.visibility = Window.FullScreen;
        activate();
        show(tooltipScene);
        wait(500);
        switchTo(0);
        const cell = cellOf(tooltipPanel, 0);
        mouseMove(cell);
        tryVerify(() => cell.subText.includes("Minimized"), 5000);
        wait(1500); // the tooltip's delay and fade-in
        const corner = tooltipPanel.mapToGlobal(0, 0);
        request("tooltip", Math.round(corner.x), Math.round(corner.y));
        mouseMove(testCase, 1, 1);
    }

    function request(name, x, y) {
        const stem = `${folder}${theme}-${name}@${x},${y}@${Date.now()}`;
        const put = new XMLHttpRequest();
        put.open("PUT", `file://${stem}.request`, false);
        put.send("");
        tryVerify(() => {
            const get = new XMLHttpRequest();
            get.open("GET", `file://${stem}.done`, false);
            get.send();
            return get.responseText.length > 0;
        }, 15000, "scripts/media.sh took the screenshot");
    }
}

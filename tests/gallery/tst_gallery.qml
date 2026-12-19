/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Not a test: a picture of every look, for checking by eye. It puts the real
// indicator on Plasma's own panel background, in each style and shape, on
// horizontal panels 24 to 96 px tall and vertical ones 32 to 64 px wide, for
// 1, 2, 5 and 12 desktops, and saves one image per desktop count to
// build/screenshots/. Run it with scripts/screenshots.sh.

import QtQuick
import QtTest

import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.components as PlasmaComponents3

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "Gallery"
    width: gallery.implicitWidth
    height: gallery.implicitHeight
    visible: true
    when: windowShown

    readonly property var looks: [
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
    readonly property bool dark: Kirigami.Theme.textColor.hslLightness > 0.5

    // Adds and removes desktops in KWin, and picks the current one.
    DesktopState {
        id: desktops

        screenName: ""
    }

    component PanelSample: KSvg.FrameSvgItem {
        id: sample

        required property var look
        required property bool vertical
        required property int thickness

        imagePath: "widgets/panel-background"
        width: vertical ? thickness + margins.left + margins.right : indicator.implicitWidth
                          + margins.left + margins.right
        height: vertical ? indicator.implicitHeight + margins.top + margins.bottom : thickness + margins.top
                           + margins.bottom

        Indicator {
            id: indicator

            x: sample.margins.left
            y: sample.margins.top
            width: sample.vertical ? sample.thickness : implicitWidth
            height: sample.vertical ? implicitHeight : sample.thickness
            screenName: ""
            vertical: sample.vertical
            indicatorStyle: sample.look.style
            circle: sample.look.circle
            markOccupied: true
            clickable: false
            scrollable: false
        }
    }

    Rectangle {
        anchors.fill: parent
        color: testCase.dark ? "#4d5257" : "#b8bec4"
    }

    Column {
        id: gallery

        padding: 24
        spacing: 20

        PlasmaComponents3.Label {
            id: caption

            wrapMode: Text.NoWrap

            font.bold: true
        }

        Repeater {
            model: testCase.looks

            delegate: Column {
                id: lookColumn

                required property var modelData

                spacing: 8

                PlasmaComponents3.Label {
                    text: lookColumn.modelData.title
                }

                Row {
                    spacing: 16

                    Repeater {
                        model: [24, 32, 44, 64, 96]

                        delegate: PanelSample {
                            required property int modelData

                            look: lookColumn.modelData
                            vertical: false
                            thickness: modelData
                        }
                    }

                    Repeater {
                        model: [32, 48, 64]

                        delegate: PanelSample {
                            required property int modelData

                            look: lookColumn.modelData
                            vertical: true
                            thickness: modelData
                        }
                    }
                }
            }
        }
    }

    Component {
        id: windowComponent

        Window {
            title: "Probe"
            width: 200
            height: 100
            visible: true
        }
    }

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

    function test_pictures_data() {
        return [
                    {
                        tag: "1",
                        count: 1,
                        current: 0
                    },
                    {
                        tag: "2",
                        count: 2,
                        current: 1
                    },
                    {
                        tag: "5",
                        count: 5,
                        current: 2
                    },
                    {
                        tag: "12",
                        count: 12,
                        current: 9
                    }
                ];
    }

    function test_pictures(data) {
        setDesktopCount(data.count);
        // Windows on the first desktop and the last but one, to show the marks.
        for (const index of [0, Math.max(0, data.count - 2)]) {
            desktops.switchTo(index);
            tryCompare(desktops, "currentIndex", index);
            const probe = createTemporaryObject(windowComponent, null);
            tryVerify(() => probe.active, 5000);
        }
        desktops.switchTo(data.current);
        tryCompare(desktops, "currentIndex", data.current);
        const scheme = dark ? "dark" : "light";
        caption.text = `${data.count} desktop${data.count === 1 ? "" : "s"}, current: 
${data.current + 1} (${scheme})`;
        // Let the highlight and the pill finish moving.
        wait(Kirigami.Units.longDuration * 3);
        waitForRendering(gallery);

        const folder = Qt.resolvedUrl("../../build/screenshots/").toString().replace("file://", "");
        const file = `${folder}${scheme}-${data.count}-desktops.png`;
        grabImage(gallery).save(file);
    }
}

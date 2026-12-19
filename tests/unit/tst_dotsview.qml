/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtTest

import org.kde.kirigami as Kirigami

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "DotsView"
    width: 600
    height: 300
    visible: true
    when: windowShown

    // The dot is 29% of the widget's thickness: 8 px at the 28 px that Plasma's
    // default 44 px panel gives its widgets inside its margins.
    readonly property real baseDot: 8

    Component {
        id: viewComponent

        DotsView {
            width: implicitWidth
            height: 28
            count: 5
            currentIndex: 1
            names: ["Desktop 1", "Desktop 2", "Work", "Desktop 4", "Desktop 5"]
            vertical: false
            clickable: false
        }
    }

    // An accent colour the test can change while the view is showing.
    property color accent: "#3daee9"

    Component {
        id: themedComponent

        Item {
            readonly property Item view: themedView

            width: 300
            height: 28
            Kirigami.Theme.inherit: false
            Kirigami.Theme.highlightColor: testCase.accent

            DotsView {
                id: themedView

                width: implicitWidth
                height: 28
                count: 5
                currentIndex: 1
                names: ["Desktop 1", "Desktop 2", "Work", "Desktop 4", "Desktop 5"]
                vertical: false
                clickable: false
            }
        }
    }

    Component {
        id: spyComponent

        SignalSpy {
            signalName: "activated"
        }
    }

    // Stands in for KI18n, which Plasma provides at run time.
    function i18nc(context, text, ...args) {
        return args.reduce((result, arg, i) => result.replace("%" + (i + 1), arg), text);
    }

    function createView(properties) {
        const view = createTemporaryObject(viewComponent, testCase, properties ?? {});
        verify(view);
        waitForRendering(view);
        return view;
    }

    function cell(view, index) {
        const found = findChild(view, "desktop-" + (index + 1));
        verify(found, "cell for desktop " + (index + 1));
        return found;
    }

    function dot(view, index) {
        const cell = findChild(view, "desktop-" + (index + 1));
        verify(cell, "cell for desktop " + (index + 1));
        return findChild(cell, "dot");
    }

    function namesFor(count) {
        const names = [];
        for (let i = 1; i <= count; ++i) {
            names.push("Desktop " + i);
        }
        return names;
    }

    function test_screenReadersHearTheActionAndTheCurrentDesktop() {
        const view = createView({
                                    count: 3,
                                    currentIndex: 1,
                                    names: ["Mail", "Work", "Music"],
                                    clickable: true
                                });
        compare(cell(view, 0).Accessible.name, "Mail");
        compare(cell(view, 0).Accessible.description, "Switch to Mail");
        verify(!cell(view, 0).Accessible.checked);
        verify(cell(view, 1).Accessible.checked);
        view.currentIndex = 2;
        verify(!cell(view, 1).Accessible.checked);
        verify(cell(view, 2).Accessible.checked);
    }

    function isAccent(color) {
        return Qt.colorEqual(color, Kirigami.Theme.highlightColor);
    }

    function test_hoverTintsTheDotWithTheAccent() {
        const view = createView({
                                    clickable: true,
                                    currentIndex: 1
                                });
        verify(!isAccent(dot(view, 2).color));
        mouseMove(cell(view, 2));
        tryVerify(() => isAccent(dot(view, 2).color));
        compare(dot(view, 2).width, view.inactiveDot); // still a dot, not a pill
        mouseMove(view, -10, -10);
        tryVerify(() => !isAccent(dot(view, 2).color));
    }

    function test_noHoverTintWhenClickingIsOff() {
        const view = createView({
                                    clickable: false,
                                    currentIndex: 1
                                });
        mouseMove(cell(view, 2));
        wait(400);
        verify(!isAccent(dot(view, 2).color));
    }

    function test_keyboardFocusTintsLikeHover() {
        const view = createView({
                                    clickable: true,
                                    currentIndex: 1
                                });
        cell(view, 3).forceActiveFocus();
        tryVerify(() => isAccent(dot(view, 3).color));
    }

    function test_showsOneDotPerDesktop() {
        const view = createView();
        for (let i = 0; i < 5; ++i) {
            verify(dot(view, i));
        }
        compare(findChild(view, "desktop-6"), null);
    }

    function test_inactiveDotsAreSmallAndFaint() {
        const view = createView();
        compare(dot(view, 0).width, Math.round(baseDot * 0.75));
        compare(dot(view, 0).height, Math.round(baseDot * 0.75));
        fuzzyCompare(dot(view, 0).color.a, 0.5, 0.01);
    }

    function test_currentDotIsAnAccentPill() {
        const view = createView();
        tryCompare(dot(view, 1), "width", Math.round(baseDot * 3.25));
        compare(dot(view, 1).height, baseDot);
        compare(dot(view, 1).radius, baseDot / 2);
        compare(dot(view, 1).color, Kirigami.Theme.highlightColor);
    }

    function test_pillLengthFollowsGnomeForTheDesktopCount() {
        const two = createView({
                                   count: 2,
                                   names: namesFor(2),
                                   currentIndex: 0
                               });
        tryCompare(dot(two, 0), "width", Math.round(baseDot * 3.625));
        const eight = createView({
                                     count: 8,
                                     names: namesFor(8),
                                     currentIndex: 0
                                 });
        tryCompare(dot(eight, 0), "width", Math.round(baseDot * 2.75));
    }

    function test_pillMovesToTheNewDesktop() {
        const view = createView();
        view.currentIndex = 3;
        tryCompare(dot(view, 3), "width", Math.round(baseDot * 3.25));
        tryCompare(dot(view, 1), "width", Math.round(baseDot * 0.75));
    }

    function test_noPillWhileCurrentIsUnknown() {
        const view = createView({
                                    currentIndex: -1
                                });
        for (let i = 0; i < 5; ++i) {
            compare(dot(view, i).width, Math.round(baseDot * 0.75));
        }
    }

    function test_verticalPillIsTall() {
        const view = createView({
                                    vertical: true,
                                    width: 28,
                                    height: 300
                                });
        tryCompare(dot(view, 1), "height", Math.round(baseDot * 3.25));
        compare(dot(view, 1).width, baseDot);
        const first = findChild(view, "desktop-1");
        const second = findChild(view, "desktop-2");
        compare(second.x, first.x);
        verify(second.y > first.y);
    }

    function test_clickSwitchesWhenClickingIsOn() {
        const view = createView({
                                    clickable: true
                                });
        const spy = createTemporaryObject(spyComponent, testCase, {
                                              target: view
                                          });
        mouseClick(findChild(view, "desktop-4"));
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0], 3);
    }

    function test_hitAreaIsBiggerThanTheDot() {
        // Tiny dots would be hard to click, so each desktop's area is larger.
        const view = createView({
                                    clickable: true
                                });
        const cell = findChild(view, "desktop-1");
        verify(cell.height > dot(view, 0).height * 2);
        verify(cell.width > dot(view, 0).width);
    }

    function test_followsAccentColourChanges() {
        testCase.accent = "#3daee9";
        const themed = createTemporaryObject(themedComponent, testCase);
        verify(themed);
        const view = themed.view;
        waitForRendering(view);
        tryCompare(dot(view, 1), "color", Qt.color("#3daee9"));
        testCase.accent = "#e93d58";
        tryCompare(dot(view, 1), "color", Qt.color("#e93d58"));
    }

    function test_dotsGrowAndShrinkWithThePanel() {
        // 40 px is what a 56 px panel gives its widgets.
        const thick = createView({
                                     height: 40
                                 });
        tryCompare(dot(thick, 1), "height", 12);
        compare(dot(thick, 0).width, 9);
        const thin = createView({
                                    height: 14
                                });
        tryCompare(dot(thin, 1), "height", 4);
        compare(dot(thin, 0).width, 3);
    }

    function test_sizeStaysStillWhileThePillMoves() {
        // The panel lays out its widgets from this size: if it followed the
        // animation, neighbouring widgets would shift on every switch.
        const view = createView();
        const settled = view.implicitWidth;
        const widths = [];
        view.currentIndex = 3;
        const pillWidths = new Set();
        for (let i = 0; i < 20; ++i) {
            widths.push(view.implicitWidth);
            pillWidths.add(dot(view, 3).width);
            wait(10);
        }
        verify(pillWidths.size > 2, "the pill was seen stretching");
        tryCompare(dot(view, 3), "width", Math.round(baseDot * 3.25));
        compare(widths.filter(width => width !== settled), []);
    }

    function createMarkedView(properties) {
        // Desktop 2 is current; 1, 2 and 4 have windows.
        return createView(Object.assign({
                                            ids: ["a", "b", "c", "d", "e"],
                                            occupiedIds: ["a", "b", "d"]
                                        }, properties));
    }

    function test_desktopsWithWindowsAreGreyPillsAcrossThePanel() {
        const view = createMarkedView();
        for (const [index, height] of [[0, 14], [1, baseDot], [2, 6], [3, 14], [4, 6]]) {
            compare(dot(view, index).height, height, "desktop " + (index + 1));
        }
        compare(dot(view, 0).width, dot(view, 2).width, "as narrow as a dot");
        compare(dot(view, 0).radius, 3);
        verify(Qt.colorEqual(dot(view, 0).color, dot(view, 2).color), "as grey as the dots");
    }

    function test_marksLieAcrossVerticalPanels() {
        const view = createMarkedView({
                                          vertical: true,
                                          width: 28,
                                          height: 300
                                      });
        compare(dot(view, 0).width, 14);
        compare(dot(view, 0).height, 6);
    }

    function test_marksFitThePanelAndDifferFromDots_data() {
        return [
                    {
                        tag: "very thin",
                        thickness: 8
                    },
                    {
                        tag: "thin",
                        thickness: 16
                    },
                    {
                        tag: "thick",
                        thickness: 80
                    }
                ];
    }

    function test_marksFitThePanelAndDifferFromDots(data) {
        const view = createMarkedView({
                                          height: data.thickness
                                      });
        verify(dot(view, 0).height >= dot(view, 2).height * 2, "clearly taller than a dot");
        verify(dot(view, 0).height <= cell(view, 0).height, "inside its clickable area");
    }

    function test_aDotStretchesWhenAWindowOpensAndShrinksBack() {
        const view = createMarkedView();
        view.occupiedIds = ["a", "b", "c", "d"];
        tryCompare(dot(view, 2), "height", 14);
        view.occupiedIds = ["a", "b", "d"];
        tryCompare(dot(view, 2), "height", 6);
    }

    function test_marksNeverChangeTheWidgetsLength_data() {
        return [
                    {
                        tag: "horizontal",
                        vertical: false,
                        size: "implicitWidth"
                    },
                    {
                        tag: "vertical",
                        vertical: true,
                        size: "implicitHeight"
                    }
                ];
    }

    function test_marksNeverChangeTheWidgetsLength(data) {
        // Otherwise its neighbours on the panel would shift.
        const view = createMarkedView(data.vertical ? {
                                                          vertical: true,
                                                          width: 28,
                                                          height: 300
                                                      } : {});
        const settled = view[data.size];
        const lengths = new Set();
        const watch = () => {
            for (let i = 0; i < 30; ++i) {
                lengths.add(view[data.size]);
                wait(10);
            }
        };
        view.currentIndex = 2; // from a desktop with windows to an empty one
        watch();
        view.currentIndex = 3; // and on to one with windows
        watch();
        view.occupiedIds = ["a", "b", "c", "d", "e"];
        watch();
        view.occupiedIds = [];
        watch();
        compare([...lengths], [settled]);
    }

    function test_hoverTintsAMarkAndKeepsItsSize() {
        const view = createMarkedView({
                                          clickable: true
                                      });
        mouseMove(cell(view, 3));
        tryVerify(() => isAccent(dot(view, 3).color));
        compare(dot(view, 3).width, 6);
        compare(dot(view, 3).height, 14);
        mouseMove(view, -10, -10);
    }
}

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

    name: "NumbersView"
    width: 600
    height: 200
    visible: true
    when: windowShown

    Component {
        id: viewComponent

        NumbersView {
            width: implicitWidth
            height: 44
            count: 5
            currentIndex: 1
            names: ["Desktop 1", "Desktop 2", "Work", "Desktop 4", "Desktop 5"]
            vertical: false
            circle: true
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
            height: 44
            Kirigami.Theme.inherit: false
            Kirigami.Theme.highlightColor: testCase.accent

            NumbersView {
                id: themedView

                width: implicitWidth
                height: 44
                count: 5
                currentIndex: 1
                names: ["Desktop 1", "Desktop 2", "Work", "Desktop 4", "Desktop 5"]
                vertical: false
                circle: true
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

    function highlight(view) {
        return findChild(view, "highlight");
    }

    // A cell's position in the view's coordinates, where the highlight lives.
    function positionInView(view, index) {
        return cell(view, index).mapToItem(view, 0, 0);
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

    function test_showsOneNumberPerDesktop() {
        const view = createView();
        for (let i = 0; i < 5; ++i) {
            compare(findChild(cell(view, i), "label").text, String(i + 1));
        }
        compare(findChild(view, "desktop-6"), null);
    }

    function test_highlightSitsOnTheCurrentDesktop() {
        const view = createView();
        tryCompare(highlight(view), "x", positionInView(view, 1).x);
        view.currentIndex = 3;
        tryCompare(highlight(view), "x", positionInView(view, 3).x);
    }

    function test_highlightStaysOnTheDesktopWhenDesktopsAreAddedOrRemoved() {
        // Adding or removing a desktop rebuilds every cell; the highlight
        // must move to the rebuilt cell at once, not slide in from the side.
        const view = createView({
                                    count: 4,
                                    currentIndex: 1
                                });
        tryCompare(highlight(view), "x", positionInView(view, 1).x);
        wait(50); // let animations switch on
        view.count = 5;
        wait(20); // well under an animation's length
        verify(highlight(view).visible);
        compare(highlight(view).x, positionInView(view, 1).x);
        view.count = 4;
        wait(20);
        verify(highlight(view).visible);
        compare(highlight(view).x, positionInView(view, 1).x);
    }

    function test_highlightAppearsInPlaceWhenTheCurrentDesktopBecomesKnown() {
        // No sliding in from the corner when the current desktop arrives late.
        const view = createView({
                                    count: 6,
                                    currentIndex: -1
                                });
        wait(100); // well past the first layout
        view.currentIndex = 3;
        verify(highlight(view).visible);
        compare(highlight(view).x, positionInView(view, 3).x);
    }

    function test_highlightGoesStraightToTheNewDesktop() {
        // Switching must never send the highlight via the corner or hide it.
        const view = createView({
                                    count: 4,
                                    currentIndex: 1
                                });
        tryCompare(highlight(view), "x", positionInView(view, 1).x);
        const start = highlight(view).x;
        let lowest = start;
        let hidden = false;
        highlight(view).xChanged.connect(() => lowest = Math.min(lowest, highlight(view).x));
        highlight(view).visibleChanged.connect(() => hidden = hidden || !highlight(view).visible);
        view.currentIndex = 2;
        tryCompare(highlight(view), "x", positionInView(view, 2).x);
        compare(lowest, start);
        verify(!hidden);
    }

    function test_highlightHiddenWhileCurrentIsUnknown() {
        const view = createView({
                                    currentIndex: -1
                                });
        compare(highlight(view).visible, false);
    }

    function test_circleIsRoundAndSquircleIsNot() {
        const round = createView({
                                     circle: true
                                 });
        compare(highlight(round).radius, highlight(round).height / 2);
        const squircle = createView({
                                        circle: false
                                    });
        verify(highlight(squircle).radius > 0);
        verify(highlight(squircle).radius < highlight(squircle).height / 2);
    }

    function test_twoDigitNumbersGetAWiderCellOnAThinPanel() {
        const names = [];
        for (let i = 1; i <= 12; ++i) {
            names.push("Desktop " + i);
        }
        const view = createView({
                                    count: 12,
                                    names: names,
                                    currentIndex: 9,
                                    height: 18
                                });
        verify(cell(view, 9).width > cell(view, 8).width);
        tryCompare(highlight(view), "width", cell(view, 9).width);
    }

    function test_cellsAreSquareAndSmallerThanThePanel() {
        const view = createView();
        compare(cell(view, 0).width, cell(view, 0).height);
        verify(cell(view, 0).height < view.height);
    }

    function test_numbersAreSystemSizeOnAThinPanel() {
        // As Pager: readable at the system font size, not shrunk with the panel.
        const view = createView({
                                    height: 24
                                });
        const label = findChild(cell(view, 0), "label");
        compare(label.font.pixelSize, Kirigami.Theme.defaultFont.pixelSize);
        verify(cell(view, 0).height <= view.height);
    }

    function test_numbersUseTheSystemFont() {
        // As Pager: only the size is the widget's; family, weight and style
        // are what the user chose in System Settings.
        const view = createView();
        const font = findChild(cell(view, 0), "label").font;
        compare(font.family, Kirigami.Theme.defaultFont.family);
        compare(font.weight, Kirigami.Theme.defaultFont.weight);
        compare(font.italic, Kirigami.Theme.defaultFont.italic);
    }

    function test_numbersGrowWithThePanelLikeIcons() {
        // A 56 px panel gives its widgets 40 px, inside its margins. Above the
        // system font size, the circle is 85% of that and the number 55% of the circle.
        const view = createView({
                                    height: 40
                                });
        compare(cell(view, 0).height, 34);
        const label = findChild(cell(view, 0), "label");
        compare(label.font.pixelSize, Math.round(34 * 0.55));
        const thicker = createView({
                                       height: 48
                                   });
        verify(cell(thicker, 0).height > cell(view, 0).height);
    }

    function test_numbersShrinkOnlyWhenThePanelIsTooThinForTheSystemFont() {
        const view = createView({
                                    height: 16
                                });
        const label = findChild(cell(view, 0), "label");
        verify(label.font.pixelSize < Kirigami.Theme.defaultFont.pixelSize);
        verify(cell(view, 0).height <= 16);
    }

    function test_verticalStacksTheDesktops() {
        const view = createView({
                                    vertical: true,
                                    width: 44,
                                    height: 300
                                });
        compare(cell(view, 1).x, cell(view, 0).x);
        verify(cell(view, 1).y > cell(view, 0).y);
        tryCompare(highlight(view), "y", positionInView(view, 1).y);
    }

    function test_clickSwitchesWhenClickingIsOn() {
        const view = createView({
                                    clickable: true
                                });
        const spy = createTemporaryObject(spyComponent, testCase, {
                                              target: view
                                          });
        mouseClick(cell(view, 3));
        compare(spy.count, 1);
        compare(spy.signalArguments[0][0], 3);
    }

    function test_clickDoesNothingWhenClickingIsOff() {
        const view = createView({
                                    clickable: false
                                });
        const spy = createTemporaryObject(spyComponent, testCase, {
                                              target: view
                                          });
        mouseClick(cell(view, 3));
        compare(spy.count, 0);
    }

    function label(view, index) {
        return findChild(cell(view, index), "label");
    }

    function isAccent(color) {
        return Qt.colorEqual(color, Kirigami.Theme.highlightColor);
    }

    function test_hoverTintsTheNumberWithTheAccent() {
        const view = createView({
                                    clickable: true,
                                    currentIndex: 1
                                });
        verify(!isAccent(label(view, 2).color));
        mouseMove(cell(view, 2));
        tryVerify(() => isAccent(label(view, 2).color));
        mouseMove(view, -10, -10);
        tryVerify(() => !isAccent(label(view, 2).color));
    }

    function test_noHoverTintWhenClickingIsOff() {
        const view = createView({
                                    clickable: false,
                                    currentIndex: 1
                                });
        mouseMove(cell(view, 2));
        wait(50);
        verify(!isAccent(label(view, 2).color));
    }

    function test_currentDesktopKeepsItsLookOnHover() {
        const view = createView({
                                    clickable: true,
                                    currentIndex: 1
                                });
        mouseMove(cell(view, 1));
        wait(50);
        verify(Qt.colorEqual(label(view, 1).color, Kirigami.Theme.highlightedTextColor));
    }

    function test_keyboardFocusTintsLikeHover() {
        const view = createView({
                                    clickable: true,
                                    currentIndex: 1
                                });
        cell(view, 3).forceActiveFocus();
        tryVerify(() => isAccent(label(view, 3).color));
    }

    function test_noThemeFramesAreMade() {
        // Plasma's theme frames keep memory per object; the tint needs none.
        const view = createView({
                                    clickable: true
                                });
        mouseMove(cell(view, 2));
        wait(50);
        compare(findChild(view, "hoverFrame"), null);
    }

    function test_keyboardSwitchesWhenClickingIsOn() {
        const view = createView({
                                    clickable: true
                                });
        const spy = createTemporaryObject(spyComponent, testCase, {
                                              target: view
                                          });
        const target = cell(view, 2);
        target.forceActiveFocus();
        keyClick(Qt.Key_Return);
        keyClick(Qt.Key_Space);
        compare(spy.count, 2);
        compare(spy.signalArguments[0][0], 2);
    }

    function test_notFocusableWhenClickingIsOff() {
        const view = createView({
                                    clickable: false
                                });
        compare(cell(view, 2).activeFocusOnTab, false);
    }

    function test_accessibleNameIsTheDesktopName() {
        const view = createView({
                                    clickable: true
                                });
        compare(cell(view, 2).Accessible.name, "Work");
        compare(cell(view, 2).Accessible.role, Accessible.Button);
        const readOnly = createView({
                                        clickable: false
                                    });
        compare(cell(readOnly, 2).Accessible.role, Accessible.StaticText);
    }

    function test_followsAccentColourChanges() {
        testCase.accent = "#3daee9";
        const themed = createTemporaryObject(themedComponent, testCase);
        verify(themed);
        const view = themed.view;
        waitForRendering(view);
        tryCompare(highlight(view), "color", Qt.color("#3daee9"));
        testCase.accent = "#e93d58";
        tryCompare(highlight(view), "color", Qt.color("#e93d58"));
    }

    function outline(view, index) {
        return findChild(cell(view, index), "outline");
    }

    function createMarkedView(properties) {
        // Desktop 2 is current; 1, 2 and 4 have windows.
        return createView(Object.assign({
                                            ids: ["a", "b", "c", "d", "e"],
                                            occupiedIds: ["a", "b", "d"]
                                        }, properties));
    }

    function test_desktopsWithWindowsAreOutlined() {
        const view = createMarkedView();
        for (const [index, opacity] of [[0, 1], [1, 0], [2, 0], [3, 1], [4, 0]]) {
            compare(outline(view, index).opacity, opacity, "desktop " + (index + 1));
        }
        compare(outline(view, 0).color.a, 0);
        verify(Qt.colorEqual(outline(view, 0).border.color, Qt.alpha(Kirigami.Theme.textColor,
                                                                     0.5)));

    }

    function test_nothingIsOutlinedByDefault() {
        const view = createView();
        for (let i = 0; i < 5; ++i) {
            compare(outline(view, i).opacity, 0);
        }
    }

    function test_outlineHasTheHighlightsShapeAndSize_data() {
        return [
                    {
                        tag: "circle",
                        circle: true
                    },
                    {
                        tag: "squircle",
                        circle: false
                    }
                ];
    }

    function test_outlineHasTheHighlightsShapeAndSize(data) {
        const view = createMarkedView({
                                          circle: data.circle
                                      });
        compare(outline(view, 0).radius, highlight(view).radius);
        compare(outline(view, 0).width, highlight(view).width);
        compare(outline(view, 0).height, highlight(view).height);
    }

    function test_outlineGrowsWithThePanel() {
        // What 44 px and 80 px panels give their widgets.
        compare(outline(createMarkedView({
                                             height: 28
                                         }), 0).border.width, 1);
        compare(outline(createMarkedView({
                                             height: 64
                                         }), 0).border.width, 2);
    }

    function test_outliningMovesNothing() {
        const view = createMarkedView();
        const width = view.implicitWidth;
        view.occupiedIds = ["a", "b", "c", "d", "e"];
        compare(view.implicitWidth, width);
        tryCompare(outline(view, 2), "opacity", 1);
        compare(view.implicitWidth, width);
    }

    function test_outlineStaysBehindWhenSwitchingAway() {
        const view = createMarkedView();
        view.currentIndex = 3;
        tryCompare(outline(view, 1), "opacity", 1);
        tryCompare(outline(view, 3), "opacity", 0);
    }

    function test_outlinesFollowTheirDesktopsWhenOneIsInserted() {
        const view = createMarkedView();
        view.ids = ["new", "a", "b", "c", "d"];
        view.currentIndex = 2;
        for (const [index, opacity] of [[0, 0], [1, 1], [2, 0], [3, 0], [4, 1]]) {
            tryCompare(outline(view, index), "opacity", opacity);
        }
    }

    function test_hoverTintsOnlyTheNumberOfAnOutlinedDesktop() {
        const view = createMarkedView({
                                          clickable: true
                                      });
        const border = outline(view, 3).border.color;
        mouseMove(cell(view, 3));
        tryVerify(() => Qt.colorEqual(findChild(cell(view, 3), "label").color,
                                      Kirigami.Theme.highlightColor));
        verify(Qt.colorEqual(outline(view, 3).border.color, border));
        compare(outline(view, 3).opacity, 1);
        mouseMove(view, -10, -10);
    }
}

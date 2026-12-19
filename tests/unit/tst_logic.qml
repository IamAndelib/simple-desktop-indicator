/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtTest

import "../../package/contents/ui/Logic.mjs" as Logic

TestCase {
    name: "Logic"

    // stepTarget(current, count, direction, wrap): index to switch to, or -1 for "stay".

    function test_stepTarget_movesOneDesktop() {
        compare(Logic.stepTarget(1, 4, 1, false), 2);
        compare(Logic.stepTarget(2, 4, -1, false), 1);
    }

    function test_stepTarget_stopsAtTheEndsWithoutWrap() {
        compare(Logic.stepTarget(3, 4, 1, false), -1);
        compare(Logic.stepTarget(0, 4, -1, false), -1);
    }

    function test_stepTarget_wrapsAtTheEndsWithWrap() {
        compare(Logic.stepTarget(3, 4, 1, true), 0);
        compare(Logic.stepTarget(0, 4, -1, true), 3);
    }

    function test_stepTarget_twoDesktops() {
        compare(Logic.stepTarget(0, 2, 1, false), 1);
        compare(Logic.stepTarget(1, 2, 1, true), 0);
        compare(Logic.stepTarget(1, 2, 1, false), -1);
    }

    function test_stepTarget_twelveDesktops() {
        compare(Logic.stepTarget(10, 12, 1, false), 11);
        compare(Logic.stepTarget(11, 12, 1, true), 0);
    }

    function test_stepTarget_oneDesktopNeverMoves() {
        compare(Logic.stepTarget(0, 1, 1, true), -1);
        compare(Logic.stepTarget(0, 1, -1, true), -1);
    }

    function test_stepTarget_unknownCurrentNeverMoves() {
        compare(Logic.stepTarget(-1, 4, 1, true), -1);
        compare(Logic.stepTarget(4, 4, -1, true), -1);
        compare(Logic.stepTarget(0, 0, 1, true), -1);
    }

    // wheelSteps(accumulated, delta): { steps, remainder }. One notch is 120 units;
    // scrolling up (positive delta) goes to the previous desktop, as in Pager.

    function test_wheelSteps_oneNotchDownIsOneStepForward() {
        compare(Logic.wheelSteps(0, -120), {
                    steps: 1,
                    remainder: 0
                });
    }

    function test_wheelSteps_oneNotchUpIsOneStepBack() {
        compare(Logic.wheelSteps(0, 120), {
                    steps: -1,
                    remainder: 0
                });
    }

    function test_wheelSteps_smallTouchpadDeltasAddUp() {
        let accumulated = 0;
        for (let i = 0; i < 7; ++i) {
            const result = Logic.wheelSteps(accumulated, -15);
            compare(result.steps, 0, "no step before a full notch");
            accumulated = result.remainder;
        }
        compare(accumulated, -105);
        compare(Logic.wheelSteps(accumulated, -15), {
                    steps: 1,
                    remainder: 0
                });
    }

    function test_wheelSteps_hugeDeltaIsSeveralSteps() {
        compare(Logic.wheelSteps(0, -360), {
                    steps: 3,
                    remainder: 0
                });
    }

    function test_wheelSteps_leftoverIsDroppedAfterAStep() {
        // Pager clears what is left over once it has moved, so a fast
        // flick never carries a partial notch into the next gesture.
        compare(Logic.wheelSteps(0, -200), {
                    steps: 1,
                    remainder: 0
                });
    }

    function test_wheelSteps_directionChangeCancelsOut() {
        compare(Logic.wheelSteps(-100, 60), {
                    steps: 0,
                    remainder: -40
                });
    }

    // dotWidthMultiplier(count): how much wider the current dot is (GNOME Shell's values).

    function test_dotWidthMultiplier_matchesGnome() {
        compare(Logic.dotWidthMultiplier(1), 3.625);
        compare(Logic.dotWidthMultiplier(2), 3.625);
        compare(Logic.dotWidthMultiplier(3), 3.25);
        compare(Logic.dotWidthMultiplier(5), 3.25);
        compare(Logic.dotWidthMultiplier(6), 2.75);
        compare(Logic.dotWidthMultiplier(20), 2.75);
    }

    // windowListText(visible, minimized, i18ncp): the tooltip's window list, as Pager writes it.

    // Stands in for KI18n's i18ncp, which Plasma provides at run time.
    function i18ncp(context, singular, plural, n) {
        return (n === 1 ? singular : plural).replace("%1", n);
    }

    readonly property string listStyle: "<style>ul { margin: 0; }</style>"

    function test_windowListText_emptyDesktopHasNoText() {
        compare(Logic.windowListText([], [], i18ncp), "");
    }

    function test_windowListText_oneWindowIsJustItsTitle() {
        compare(Logic.windowListText(["Konsole"], [], i18ncp), listStyle + "Konsole");
    }

    function test_windowListText_severalWindowsAreAList() {
        compare(Logic.windowListText(["Konsole", "Dolphin"], [], i18ncp), listStyle
                + "2 Windows:<ul><li>Konsole</li><li>Dolphin</li></ul>");
    }

    function test_windowListText_minimizedWindowsHaveTheirOwnList() {
        compare(Logic.windowListText(["Konsole"], ["Stremio"], i18ncp), listStyle
                + "Konsole<br><br>1 Minimized Window:<ul><li>Stremio</li></ul>");
        compare(Logic.windowListText(["A", "B"], ["C", "D"], i18ncp), listStyle
                + "2 Windows:<ul><li>A</li><li>B</li></ul><br>"
                + "2 Minimized Windows:<ul><li>C</li><li>D</li></ul>");
        compare(Logic.windowListText([], ["Stremio"], i18ncp), listStyle
                + "1 Minimized Window:<ul><li>Stremio</li></ul>");
    }

    function test_windowListText_longListsEndWithACount() {
        const five = ["1", "2", "3", "4", "5"];
        compare(Logic.windowListText(five, [], i18ncp), listStyle
                + "5 Windows:<ul><li>1</li><li>2</li><li>3</li><li>4</li><li>5</li></ul>");
        compare(Logic.windowListText(five.concat("6", "7"), [], i18ncp), listStyle
                + "7 Windows:<ul><li>1</li><li>2</li><li>3</li><li>4</li></ul>"
                + "…and 3 other windows");
    }

    function test_windowListText_titlesAreShownAsTyped() {
        compare(Logic.windowListText(["<b>A</b> & \"B\" 'C'\u00a0D"], [], i18ncp), listStyle
                + "&lt;b&gt;A&lt;/b&gt; &amp; &quot;B&quot; &apos;C&apos;&nbsp;D");
    }

    // isListed(window, desktopId, activity): whether Pager would list a task row on a desktop.

    function window(roles) {
        return Object.assign({
                                 IsWindow: true,
                                 SkipPager: false,
                                 IsOnAllVirtualDesktops: false,
                                 VirtualDesktops: ["d1"],
                                 Activities: ["a1"]
                             }, roles);
    }

    function test_isListed_aWindowOnTheDesktopAndActivity() {
        verify(Logic.isListed(window({}), "d1", "a1"));
        verify(Logic.isListed(window({
                                         IsOnAllVirtualDesktops: true,
                                         VirtualDesktops: []
                                     }), "d2", "a1"));
        verify(Logic.isListed(window({
                                         Activities: []
                                     }), "d1", "a1"), "on all activities");
        verify(Logic.isListed(window({
                                         Activities: ["00000000-0000-0000-0000-000000000000"]
                                     }), "d1", "a1"));
    }

    function test_isListed_notOnAnotherDesktop() {
        verify(!Logic.isListed(window({}), "d2", "a1"));
    }

    function test_isListed_notOnAnotherActivity() {
        // TasksModel lets a window asking for attention past this filter; Pager does not.
        verify(!Logic.isListed(window({
                                          Activities: ["a2"]
                                      }), "d1", "a1"));
    }

    function test_isListed_notWhenSkippingPagers() {
        verify(!Logic.isListed(window({
                                          SkipPager: true
                                      }), "d1", "a1"));
    }

    function test_isListed_notAnAppStillStarting() {
        // A launch in progress has only a few roles; the rest are undefined.
        verify(!Logic.isListed({
                                   IsStartup: true,
                                   IsOnAllVirtualDesktops: true
                               }, "d1", "a1"));
    }

    // desktopsOfWindow(window, activity): the desktops a task row marks as having windows.

    function test_desktopsOfWindow_theDesktopsItIsOn() {
        compare(Logic.desktopsOfWindow(window({}), "a1"), ["d1"]);
        compare(Logic.desktopsOfWindow(window({
                                                  VirtualDesktops: ["d1", "d3"]
                                              }), "a1"), ["d1", "d3"]);
    }

    function test_desktopsOfWindow_noneWhenOnAllDesktops() {
        // It would mark every desktop, which says nothing.
        compare(Logic.desktopsOfWindow(window({
                                                  IsOnAllVirtualDesktops: true,
                                                  VirtualDesktops: []
                                              }), "a1"), []);
        compare(Logic.desktopsOfWindow(window({
                                                  IsOnAllVirtualDesktops: true
                                              }), "a1"), []);
    }

    function test_desktopsOfWindow_noneWhenTheTooltipWouldNotListIt() {
        compare(Logic.desktopsOfWindow(window({
                                                  SkipPager: true
                                              }), "a1"), []);
        compare(Logic.desktopsOfWindow(window({
                                                  Activities: ["a2"]
                                              }), "a1"), []);
        compare(Logic.desktopsOfWindow({
                                           IsStartup: true
                                       }, "a1"), []);
    }
}

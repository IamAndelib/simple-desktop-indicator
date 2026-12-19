/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// Load and leak test, run by scripts/load-test.sh inside the nested KWin:
// 10,000 desktop switches (half by scrolling), 500 desktops added and
// removed, 200 settings changes, 1,500 tooltip hovers, 2,000 switches in the
// Dots style and 600 windows opened and closed. After each batch it frees what QML no
// longer uses and records the process's memory; memory must stay flat once
// warmed up. Each "sample" and "result" line is one measurement for the report.
// (Fedora hides console.log output, so these use console.info.)

import QtQuick
import QtTest

import "../../package/contents/ui"

TestCase {
    id: testCase

    name: "Load"
    width: 400
    height: 100
    visible: true
    when: windowShown

    // Memory may wobble by this much once warmed up, from allocator and cache
    // noise; a leak of a few hundred bytes per action would pass it quickly.
    readonly property int allowedGrowthKiB: 2048

    Indicator {
        id: indicator

        width: implicitWidth
        height: 44
        screenName: ""
        vertical: false
        indicatorStyle: 0
        circle: true
        markOccupied: true
        clickable: true
        scrollable: true
    }

    SignalSpy {
        id: currentSpy

        target: indicator.desktops
        signalName: "currentIndexChanged"
    }

    SignalSpy {
        id: countSpy

        target: indicator.desktops
        signalName: "countChanged"
    }

    // Resident memory of this process, in KiB, after freeing unused QML objects.
    // Stands in for KI18n, which Plasma provides at run time.
    function i18nc(context, text, ...args) {
        return args.reduce((result, arg, i) => result.replace("%" + (i + 1), arg), text);
    }
    function i18ncp(context, singular, plural, n) {
        return (n === 1 ? singular : plural).replace("%1", n);
    }

    function residentKiB() {
        gc();
        wait(50);
        const request = new XMLHttpRequest();
        request.open("GET", "file:///proc/self/status", false);
        request.send();
        const match = /VmRSS:\s+(\d+)/.exec(request.responseText);
        verify(match, "VmRSS in /proc/self/status");
        return Number(match[1]);
    }

    function sample(phase, done) {
        const kib = residentKiB();
        console.info(`sample ${phase} ${done} ${kib}`);
        return kib;
    }

    function switchOnce(index) {
        currentSpy.clear();
        indicator.desktops.switchTo(index);
        currentSpy.wait(3000);
        compare(indicator.desktops.currentIndex, index);
    }

    function scrollOnce() {
        const expected = (indicator.desktops.currentIndex + 1) % indicator.desktops.count;
        currentSpy.clear();
        mouseWheel(indicator, 5, 5, 0, -120);
        currentSpy.wait(3000);
        compare(indicator.desktops.currentIndex, expected);
    }

    function changeCount(change) {
        const expected = indicator.desktops.count + change;
        countSpy.clear();
        if (change > 0) {
            indicator.desktops.addDesktop();
        } else {
            indicator.desktops.removeLastDesktop();
        }
        countSpy.wait(3000);
        compare(indicator.desktops.count, expected);
    }

    // Fails if memory stayed more than allowedGrowthKiB above the first batch.
    // (Strings stay short: qmlformat breaks long template strings.)
    function checkFlat(phase, samples) {
        const warm = samples[0];
        // The lowest of the last three: a leak raises them all, a brief spike only one.
        const last = Math.min(...samples.slice(-3));
        const growth = last - warm;
        console.info(`result ${phase} warm=${warm} last=${last} growth=${growth}`);
        verify(growth <= allowedGrowthKiB, `${phase}: grew ${growth} KiB after warm-up`);
    }

    function initTestCase() {
        tryCompare(indicator.desktops, "count", 4);
        // Scrolling wraps from the last desktop to the first only when
        // System Settings says so; load-test.sh runs with it on.
        tryCompare(indicator.desktops, "wrap", true);
        sample("start", 0);
    }

    function test_1_switches() {
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            for (let i = 0; i < 500; ++i) {
                switchOnce((indicator.desktops.currentIndex + 2) % indicator.desktops.count);
                scrollOnce();
            }
            samples.push(sample("switches", batch * 1000));
        }
        checkFlat("switches", samples);
    }

    function test_2_addAndRemove() {
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            for (let i = 0; i < 50; ++i) {
                changeCount(+1);
                changeCount(-1);
            }
            samples.push(sample("add-remove", batch * 50));
        }
        checkFlat("add-remove", samples);
    }

    function test_3_settings() {
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            for (let i = 0; i < 20; ++i) {
                indicator.indicatorStyle = 1 - indicator.indicatorStyle;
                indicator.circle = !indicator.circle;
                indicator.markOccupied = !indicator.markOccupied;
                indicator.clickable = !indicator.clickable;
                indicator.scrollable = !indicator.scrollable;
                waitForRendering(indicator);
            }
            samples.push(sample("settings", batch * 20));
        }
        checkFlat("settings", samples);
    }

    // Each desktop's tooltip reads its windows only while the pointer is over
    // it, so moving between desktops creates and frees a window list each time.
    // The first few hundred hovers warm up (measured flat from 600 to 5,000).
    function test_4_tooltips() {
        hoverBack(500);
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            hoverBack(100);
            samples.push(sample("tooltips", batch * 100));
        }
        checkFlat("tooltips", samples);
    }

    // The dots' own animations: each switch here moves the pill between a
    // desktop with a window, whose dot stretches again, and an empty one.
    function test_5_dots() {
        indicator.indicatorStyle = 1;
        switchOnce(1);
        tryVerify(() => indicator.occupiedIds.length === 1, 5000, "the test's own window");
        const marked = findChild(findChild(indicator, "desktop-1"), "dot");
        tryVerify(() => marked.height > marked.width);
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            for (let i = 0; i < 100; ++i) {
                switchOnce(0);
                wait(10); // cut some animations short, as quick switching does
                switchOnce(1);
            }
            samples.push(sample("dots", batch * 200));
        }
        indicator.indicatorStyle = 0;
        checkFlat("dots", samples);
    }

    Component {
        id: windowComponent

        Window {
            width: 200
            height: 100
            visible: true
        }
    }

    // Windows come and go on an otherwise empty desktop, so each one marks it
    // and unmarks it again. The first hundred warm up.
    function test_6_windows() {
        indicator.indicatorStyle = 1;
        switchOnce(1);
        tryVerify(() => indicator.occupiedIds.length === 1, 5000, "the test's own window");
        openAndClose(100);
        const samples = [];
        for (let batch = 1; batch <= 10; ++batch) {
            openAndClose(50);
            samples.push(sample("windows", batch * 50));
        }
        indicator.indicatorStyle = 0;
        checkFlat("windows", samples);
    }

    function openAndClose(times) {
        for (let i = 0; i < times; ++i) {
            const probe = windowComponent.createObject(null);
            tryVerify(() => indicator.occupiedIds.length === 2, 5000, "marked");
            probe.destroy();
            tryVerify(() => indicator.occupiedIds.length === 1, 5000, "unmarked");
        }
    }

    // Moves the pointer between the first two desktops, `times` hovers in all.
    function hoverBack(times) {
        for (let i = 0; i < times; ++i) {
            const index = i % 2;
            const cell = findChild(indicator, "desktop-" + (index + 1));
            mouseMove(cell);
            tryVerify(() => findChild(cell, "windowListLoader").item?.desktopId
                            === indicator.desktops.ids[index]);
        }
    }
}

/*
SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

SPDX-License-Identifier: GPL-2.0-or-later
*/

// The settings page, loaded the way Plasma's settings dialog loads it: the
// dialog fills in the cfg_ properties and reads them back on Apply.

import QtQuick
import QtTest

TestCase {
    id: testCase

    name: "ConfigGeneral"
    width: 700
    height: 600
    visible: true
    when: windowShown

    // Plasma gives pages its translation functions; this stands in for them.
    function i18nc(context, text) {
        return text;
    }

    Loader {
        id: loader

        anchors.fill: parent
        active: false
        source: "../../package/contents/ui/configGeneral.qml"
    }

    function init() {
        loader.active = true;
        tryCompare(loader, "status", Loader.Ready);
        // The values main.xml gives a new widget.
        const page = loader.item;
        page.cfg_indicatorStyle = 0;
        page.cfg_highlightShape = 0;
        page.cfg_markDesktopsWithWindows = true;
        page.cfg_clickToSwitch = false;
        page.cfg_scrollToSwitch = true;
        page.cfg_showWithSingleDesktop = false;
        waitForRendering(page);
    }

    function cleanup() {
        loader.active = false;
    }

    function control(name) {
        const found = findChild(loader.item, name);
        verify(found, name);
        return found;
    }

    function test_showsTheStoredSettings() {
        compare(control("numbersRadio").checked, true);
        compare(control("dotsRadio").checked, false);
        compare(control("circleRadio").checked, true);
        compare(control("markCheck").checked, true);
        compare(control("clickCheck").checked, false);
        compare(control("scrollCheck").checked, true);
        compare(control("singleDesktopCheck").checked, false);
    }

    function test_showsStoredNonDefaults() {
        loader.item.cfg_indicatorStyle = 1;
        loader.item.cfg_highlightShape = 1;
        compare(control("dotsRadio").checked, true);
        compare(control("squircleRadio").checked, true);
    }

    function test_choosingDotsStoresIt() {
        mouseClick(control("dotsRadio"));
        compare(loader.item.cfg_indicatorStyle, 1);
        mouseClick(control("numbersRadio"));
        compare(loader.item.cfg_indicatorStyle, 0);
    }

    function test_choosingSquircleStoresIt() {
        mouseClick(control("squircleRadio"));
        compare(loader.item.cfg_highlightShape, 1);
    }

    function test_shapeIsOnlyForNumbers() {
        compare(control("circleRadio").enabled, true);
        mouseClick(control("dotsRadio"));
        compare(control("circleRadio").enabled, false);
        compare(control("squircleRadio").enabled, false);
    }

    function test_shapeNoteOnlyForDots() {
        compare(control("shapeNote").visible, false);
        mouseClick(control("dotsRadio"));
        compare(control("shapeNote").visible, true);
    }

    function test_markingIsForBothStyles() {
        compare(control("markCheck").enabled, true);
        mouseClick(control("dotsRadio"));
        compare(control("markCheck").enabled, true);
    }

    function test_checkboxesStoreTheirSetting() {
        mouseClick(control("markCheck"));
        compare(loader.item.cfg_markDesktopsWithWindows, false);
        mouseClick(control("clickCheck"));
        compare(loader.item.cfg_clickToSwitch, true);
        mouseClick(control("scrollCheck"));
        compare(loader.item.cfg_scrollToSwitch, false);
        mouseClick(control("singleDesktopCheck"));
        compare(loader.item.cfg_showWithSingleDesktop, true);
    }

    function test_wrapNoteOnlyWhenScrolling() {
        compare(control("wrapRow").visible, true);
        mouseClick(control("scrollCheck"));
        compare(control("wrapRow").visible, false);
    }

    function test_endsWithTheKofiLink() {
        const link = control("kofiLink");
        compare(String(link.url), "https://ko-fi.com/iamandelib");
        verify(link.visible);
        verify(link.text.length > 0);
    }
}

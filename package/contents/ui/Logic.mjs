/*
    SPDX-FileCopyrightText: 2016 Eike Hein <hein@kde.org>
    SPDX-FileCopyrightText: 2026 Andelib Taref Ababa

    SPDX-License-Identifier: GPL-2.0-or-later
*/

// Small pure functions with no Plasma dependencies, so they can be unit tested.
// An ECMAScript module: QML loads it once and shares it between all users.

// One "notch" of a mouse wheel, in Qt's angle-delta units.
const WHEEL_NOTCH = 120;

/**
 * Which desktop to switch to when moving one step from `current`.
 *
 * @param {number} current    index of the current desktop
 * @param {number} count      number of desktops
 * @param {number} direction  +1 for the next desktop, -1 for the previous one
 * @param {boolean} wrap      whether to go round from the last desktop to the first
 * @returns {number} the index to switch to, or -1 to stay where we are
 */
export function stepTarget(current, count, direction, wrap) {
    if (count < 2 || current < 0 || current >= count) {
        return -1;
    }
    const target = current + direction;
    if (target >= 0 && target < count) {
        return target;
    }
    if (!wrap) {
        return -1;
    }
    return (target + count) % count;
}

/**
 * Turns wheel movement into desktop steps, the way Pager does.
 *
 * Small touchpad deltas are added up until they make a full notch. Scrolling up
 * (a positive delta) moves to the previous desktop. Once a step is taken, any
 * leftover is dropped, so a fast flick never carries into the next gesture.
 *
 * @param {number} accumulated  what was left over from earlier events
 * @param {number} delta        this event's angle delta
 * @returns {{steps: number, remainder: number}} steps (+ = next desktop) and the new leftover
 */
export function wheelSteps(accumulated, delta) {
    const total = accumulated + delta;
    const notches = Math.trunc(total / WHEEL_NOTCH);
    if (notches === 0) {
        return { steps: 0, remainder: total };
    }
    return { steps: -notches, remainder: 0 };
}

/**
 * How many times wider than a plain dot the current desktop's pill is.
 * These are GNOME Shell's values (js/ui/panel.js, WorkspaceIndicators).
 *
 * @param {number} count  number of desktops
 * @returns {number}
 */
export function dotWidthMultiplier(count) {
    if (count <= 2) {
        return 3.625;
    }
    if (count <= 5) {
        return 3.25;
    }
    return 2.75;
}

// Characters a window title must not bring into the tooltip's rich text.
const RICH_TEXT_ESCAPES = {
    "<": "&lt;",
    ">": "&gt;",
    "&": "&amp;",
    "'": "&apos;",
    '"': "&quot;",
    "\u00a0": "&nbsp;",
};

function escapeTitle(title) {
    return title.replace(/[<>&'"\u00a0]/g, (c) => RICH_TEXT_ESCAPES[c]);
}

function titleList(titles, i18ncp) {
    // With 5 windows, all are shown: "4 and 1 other" would take as much room.
    const maximum = titles.length === 5 ? 5 : 4;
    let text =
        "<ul><li>" + titles.slice(0, maximum).map(escapeTitle).join("</li><li>") + "</li></ul>";
    if (titles.length > maximum) {
        text += i18ncp(
            "@info:tooltip overflow label",
            "…and %1 other window",
            "…and %1 other windows",
            titles.length - maximum,
        );
    }
    return text;
}

/**
 * The window list in a desktop's tooltip, written as Pager writes it, with
 * Pager's strings so its translations apply.
 *
 * @param {string[]} visible    titles of the desktop's windows that are not minimized
 * @param {string[]} minimized  titles of its minimized windows
 * @param {Function} i18ncp     KI18n's i18ncp, which only QML code can reach
 * @returns {string} rich text, or "" for a desktop without windows
 */
export function windowListText(visible, minimized, i18ncp) {
    let text = "";
    if (visible.length === 1) {
        text += escapeTitle(visible[0]);
    } else if (visible.length > 1) {
        text +=
            i18ncp("@info:tooltip start of list", "%1 Window:", "%1 Windows:", visible.length) +
            titleList(visible, i18ncp);
    }
    if (visible.length > 0 && minimized.length > 0) {
        // A single title is not followed by a list's own line break.
        text += visible.length === 1 ? "<br><br>" : "<br>";
    }
    if (minimized.length > 0) {
        text +=
            i18ncp(
                "@info:tooltip",
                "%1 Minimized Window:",
                "%1 Minimized Windows:",
                minimized.length,
            ) + titleList(minimized, i18ncp);
    }
    // Without this, each list would add space around itself.
    return text === "" ? "" : "<style>ul { margin: 0; }</style>" + text;
}

// KActivities' id for "on all activities".
const ALL_ACTIVITIES = "00000000-0000-0000-0000-000000000000";

// Whether pagers show this task at all in `activity`, on whichever desktop.
function isShownInActivity(task, activity) {
    if (task.IsWindow !== true || task.SkipPager === true) {
        return false;
    }
    const activities = task.Activities ?? [];
    return (
        activities.length === 0 ||
        activities.includes(ALL_ACTIVITIES) ||
        activities.includes(activity)
    );
}

/**
 * Whether Pager would list a task on a desktop, as its window filter decides.
 *
 * TasksModel, the model QML can use, lets a window that asks for attention past
 * its desktop and activity filters, and includes apps still starting; Pager's
 * filter lets neither through, so this checks again.
 *
 * @param {object} task       the task's roles: IsWindow, SkipPager, IsOnAllVirtualDesktops,
 *                            VirtualDesktops and Activities (undefined when unknown)
 * @param {string} desktopId  the desktop being listed
 * @param {string} activity   the current activity's id
 * @returns {boolean} whether to list it
 */
export function isListed(task, desktopId, activity) {
    const onDesktop =
        task.IsOnAllVirtualDesktops === true || (task.VirtualDesktops ?? []).includes(desktopId);
    return onDesktop && isShownInActivity(task, activity);
}

/**
 * The desktops a task marks as having windows: those whose tooltip lists it.
 * A window on all desktops marks none, as marking every desktop says nothing.
 *
 * @param {object} task      the task's roles, as for isListed()
 * @param {string} activity  the current activity's id
 * @returns {string[]} the desktops' ids
 */
export function desktopsOfWindow(task, activity) {
    if (task.IsOnAllVirtualDesktops === true || !isShownInActivity(task, activity)) {
        return [];
    }
    return [...(task.VirtualDesktops ?? [])];
}

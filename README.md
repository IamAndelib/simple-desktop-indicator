<div align="center">

<img src="media/logo.svg" alt="" width="112">

# Simple Desktop Indicator

A small KDE Plasma 6 panel widget that shows which virtual desktop you are on, as numbers or as
GNOME-style dots.

[![Support on Ko-fi](https://img.shields.io/badge/Ko--fi-Support%20the%20widget-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/iamandelib)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/scrolling-dark.gif">
  <img alt="The widget in three looks, switching desktops as the mouse wheel turns" src="media/scrolling-light.gif">
</picture>

</div>

It is built from Plasma's own Pager, keeping only the desktop numbers, and uses only standard
Plasma parts, so it looks and behaves like the rest of your desktop: your theme, accent colour,
fonts and animation speed.

## Features

### Three looks

Numbers with the current desktop on an accent-coloured **circle** or **squircle**, or GNOME-style
**dots** where the current desktop stretches into a pill. The highlight slides from desktop to
desktop. Horizontal and vertical panels both work.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/styles-dark.png">
  <img alt="Numbers with a circle, numbers with a squircle, and dots, on horizontal and vertical panels" src="media/styles-light.png">
</picture>

### See which desktops are in use

Other desktops with windows on them are marked: a thin outline in your chosen shape around the
number, or a dot stretched into an upright pill. Minimized windows count; windows shown on all desktops
don't. Turn it off with **Desktops with windows** in the settings.

### Switch by scrolling or clicking

Scroll over the widget to move one desktop per notch (on by default). Turn on **Clicking a
desktop** to switch with a click: the desktop under the pointer is tinted with your accent colour.
The keyboard works too: Tab to a desktop, then Space or Enter.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/hovering-dark.gif">
  <img alt="Hovering tints a desktop with the accent colour; a click switches to it" src="media/hovering-light.gif">
</picture>

### Pager's tooltip

Hover a desktop to see its name and the windows on it, minimized ones listed apart, exactly as
Pager shows them.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/tooltip-dark.png">
  <img alt="The tooltip for Desktop 1, listing four windows and one minimized window" src="media/tooltip-light.png" width="420">
</picture>

### Fits any panel

The numbers and dots grow and shrink with the panel, like its icons. On thin panels the numbers
stay at your system font size as long as they fit.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/sizes-dark.png">
  <img alt="The widget on panels from 32 to 80 pixels thick" src="media/sizes-light.png">
</picture>

### Native behaviour

- Wraps from the last desktop to the first only if **Navigation wraps around** is on in System
  Settings, the same as Plasma's keyboard shortcuts.
- Hides itself when there is only one desktop, as Pager does, unless you choose otherwise.
- The right-click menu has Pager's **Add Virtual Desktop**, **Remove Virtual Desktop** and
  **Configure Virtual Desktops…**.
- Screen readers announce each desktop, which one is current, and what clicking does.
- Light on resources: idle, it uses no CPU, and memory stays flat over thousands of switches.

## Requirements

Plasma 6.8 or newer, on Wayland. Older Plasma versions and X11 sessions are not supported, to keep
the widget small and simple.

## Install

From Plasma: right-click the panel, **Add or Manage Widgets…**, **Get New Widgets…**,
**Download New Plasma Widgets**, and search for "Simple Desktop Indicator".

From a file downloaded from the [releases](https://github.com/IamAndelib/simple-desktop-indicator/releases):

```sh
kpackagetool6 --type Plasma/Applet --install simple-desktop-indicator-1.2.plasmoid
# to update a copy installed this way to a newer file:
kpackagetool6 --type Plasma/Applet --upgrade simple-desktop-indicator-<version>.plasmoid
```

Then add **Simple Desktop Indicator** to a panel.

## Settings

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/settings-dark.png">
  <img alt="The settings page" src="media/settings-light.png" width="620">
</picture>

| Setting               | Choices                         | Default |
| --------------------- | ------------------------------- | ------- |
| Style                 | Numbers, Dots                   | Numbers |
| Highlight shape       | Circle, Squircle (numbers only) | Circle  |
| Desktops with windows | Mark them                       | On      |
| Clicking a desktop    | Switches to that desktop        | Off     |
| Scrolling over it     | Switches desktops               | On      |
| With only one desktop | Show the widget anyway          | Off     |

Wrapping around follows **Navigation wraps around** in System Settings, under Virtual Desktops;
the widget has no separate setting for it.

## Known limitation

Newer KWin versions can give each screen its own virtual desktops. There, the widget shows the
desktop of the screen it is on, but clicking or scrolling switches desktops on the screen KWin
treats as active, which may be the other one. Plasma 6.8 does not have per-screen desktops yet.

## Development

Everything runs inside the `dev` distrobox; nothing is installed on the host.

```sh
npm install                     # Prettier, the only Node tool
npm run format                  # Prettier for JSON/Markdown/JS, qmlformat for QML
npm run check                   # formatting and qmllint, fails on any warning
npm test                        # unit, session, real-input and smoke tests (about 1 minute)
scripts/dev-session.sh          # the widget in a private, headless Plasma test session
scripts/media.sh                # the pictures and GIFs in media/, from the real widget
scripts/screenshots.sh          # every look at every panel size, to build/screenshots/
scripts/load-test.sh            # memory under load and idle CPU (about 15 minutes)
scripts/valgrind-check.sh       # valgrind, compared with Pager (about 12 minutes)
scripts/update-translations.sh  # refresh po/*.pot and merge it into po/*.po
scripts/build-plasmoid.sh       # build/simple-desktop-indicator-<version>.plasmoid
```

## Translations

Translations go in `po/<language>.po`, made from the template in `po/`. Plasma loads them from the
widget's package; `scripts/build-plasmoid.sh` compiles them in.

## Support

If the widget is useful to you, you can [support it on Ko-fi](https://ko-fi.com/iamandelib).
Bug reports and ideas are welcome in the
[issues](https://github.com/IamAndelib/simple-desktop-indicator/issues).

## Licence

GPL-2.0-or-later, as Plasma's Pager it is based on. See `LICENSES/` and `REUSE.toml`.

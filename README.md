# Layan Glass Configurator

Layan Glass is a macOS-inspired KDE Plasma 6 desktop style with a PyQt6 editor for panel and menu transparency, dock corner radius, and task indicator color and size. Version **1.3.0** bundles the LayanGlass17 Plasma style and the matching VioletGlass15 window decoration.

![Layan Glass desktop on Kubuntu 26.04, with translucent panel, application launcher, Dock and Violet Glass Dolphin window](docs/desktop.webp)

The theme builds on [Layan KDE](https://github.com/vinceliuice/Layan-kde), inspired by [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde), with [glass effects by david-x3d](https://github.com/david-x3d/kde-plasma-liquid-glass-theme).

## What's new in 1.3.0

- **Violet Glass 1.5** window decoration with monochrome titlebar controls and Keep Above / Keep Below buttons.
- Violet checked-state highlights for toggle buttons when the Aurorae renderer supports them.
- No automatic changes to the current desktop layout or window decoration.
- The optional [Aurorae v2 checked-state backport](https://github.com/ndrco/Aurorae) is available separately for Kubuntu 26.04 (KDE bug [516227](https://bugs.kde.org/show_bug.cgi?id=516227)). The configurator does not replace or patch KWin or Aurorae.

## Installation on Kubuntu 26.04

[Releases](https://github.com/ndrco/LayanGlass/releases) · [English guide](LayanGlass-1.3.0-EN.md) · [Русское руководство](LayanGlass-1.3.0-RU.md)

```bash
sudo apt install ./layan-glass-configurator_1.3.0-1_all.deb
layan-glass-configurator
```

Select **Violet Glass 1.5** in System Settings → Colors & Themes → Window Decorations. Add **Keep Above** and/or **Keep Below** using Configure Titlebar Buttons. A previously installed per-user VioletGlass15 theme takes precedence over the bundled system-wide copy; the package does not overwrite your home directory.

On Aurorae v2 6.6.x, the buttons work but may lose their violet highlight when the mouse is released. Use the optional [Aurorae backport](https://github.com/ndrco/Aurorae) only if you are affected and have the supported package version; upstream fixed this in Plasma 6.7.4.

## Launcher icons and panel settings

Builds from source (Debian revision 1.3.0-2) include two optional icons. The published 1.3.0-1 package predates these changes.

- **Application Dashboard** — select [kubuntu-white.svg](icons/kubuntu-white.svg) as the custom icon in the widget settings. The installed file is `/usr/share/layan-glass-configurator/icons/kubuntu-white.svg`.
- **Application Launcher** — select **WhiteSur Kubuntu Violet** in System Settings → Icons and keep the default launcher icon. The theme inherits [WhiteSur-yellow-dark](https://github.com/vinceliuice/WhiteSur-icon-theme). To change only the launcher, select [kubuntu-violet.svg](icons/WhiteSur-Kubuntu-Violet/places/scalable/kubuntu-violet.svg) directly.

The default panel and dock transparency is 95%. Menu transparency is 78%. Active and inactive task indicators are 16 and 4 units long. Existing profiles keep their saved values.

## Test and build

Requires Python 3.10+, PyQt6, Bash, dpkg and gzip.

```bash
/usr/bin/python3 test_glass.py LayanGlass17
/usr/bin/python3 test_aurorae.py VioletGlass15
./build.sh
```

[GPL v3](LICENSE) · [Component licenses](copyright) · [Theme authors](LayanGlass17/AUTHORS)

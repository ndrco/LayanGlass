# Layan Glass Configurator

Layan Glass is a macOS-inspired KDE Plasma 6 desktop style with a PyQt6 editor for panel and menu transparency, dock corner radius, and task indicator color and size. Version **1.4.0** bundles the LayanGlass17 Plasma style and the matching VioletGlass15 window decoration.

![Layan Glass desktop on Kubuntu 26.04, with translucent panel, application launcher, Dock and Violet Glass Dolphin window](docs/desktop.webp)

The theme builds on [Layan KDE](https://github.com/vinceliuice/Layan-kde), inspired by [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde), with [glass effects by david-x3d](https://github.com/david-x3d/kde-plasma-liquid-glass-theme).

## What’s new in 1.4.0

- White Kubuntu gear for Application Dashboard and violet gear for Application Launcher.
- Updated panel artwork and 95% transparency for both the top panel and dock.
- Shorter inactive task indicators (4 units). Active indicators remain 16 units long.

## Installation on Kubuntu 26.04

[Download .deb](https://github.com/ndrco/LayanGlass/releases/download/v1.4.0/layan-glass-configurator_1.4.0-1_all.deb) · [English guide](LayanGlass-1.4.0-EN.md) · [Русское руководство](LayanGlass-1.4.0-RU.md)

```bash
sudo apt install ./layan-glass-configurator_1.4.0-1_all.deb
layan-glass-configurator
```

Installation preserves the desktop layout and saved profiles. For older installations made with `install.sh`, run `layan-glass-configurator --migrate` without sudo before launching. To use the new defaults in an existing profile, select **Сбросить значения** (Reset values), then **Применить** (Apply).

## Optional desktop settings

Select **Violet Glass 1.5** in System Settings → Colors & Themes → Window Decorations. The [Aurorae backport](https://github.com/ndrco/Aurorae) is available separately.

- **Application Dashboard** — select [kubuntu-white.svg](icons/kubuntu-white.svg) as the custom icon in the widget settings. The installed file is `/usr/share/layan-glass-configurator/icons/kubuntu-white.svg`.
- **Application Launcher** — select **WhiteSur Kubuntu Violet** in System Settings → Icons and keep the default launcher icon. The theme inherits [WhiteSur-yellow-dark](https://github.com/vinceliuice/WhiteSur-icon-theme). To change only the launcher, select [kubuntu-violet.svg](icons/WhiteSur-Kubuntu-Violet/places/scalable/kubuntu-violet.svg) directly.

## Test and build

Requires Python 3.10+, PyQt6, Bash, dpkg and gzip.

```bash
/usr/bin/python3 test_glass.py LayanGlass17
/usr/bin/python3 test_aurorae.py VioletGlass15
./build.sh
```

[GPL v3](LICENSE) · [Component licenses](copyright) · [Theme authors](LayanGlass17/AUTHORS)

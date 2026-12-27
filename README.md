# Layan Glass Configurator

Layan Glass is a macOS-inspired KDE Plasma 6 desktop style with a PyQt6 editor for panel and menu transparency, dock corner radius, and task indicator color and size. Version **1.5.1** bundles the LayanGlass17 Plasma style and the matching VioletGlass15 window decoration.

![Layan Glass desktop on Kubuntu 26.04, with translucent panel, application launcher, Dock and Violet Glass Dolphin window](docs/desktop.webp)

The theme builds on [Layan KDE](https://github.com/vinceliuice/Layan-kde), inspired by [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde), with [glass effects by david-x3d](https://github.com/david-x3d/kde-plasma-liquid-glass-theme).

## What’s new in 1.5.1

Automatic setup of the top panel widget on all displays. Existing widgets keep their positions.

## Installation on Kubuntu 26.04

[Download .deb](https://github.com/ndrco/LayanGlass/releases/download/v1.5.1/layan-glass-configurator_1.5.1-1_all.deb) · [English guide](LayanGlass-1.5.1-EN.md) · [Русское руководство](LayanGlass-1.5.1-RU.md)

```bash
sudo apt install ./layan-glass-configurator_1.5.1-1_all.deb
layan-glass-configurator
```

Installation preserves saved profiles. For older installations made with `install.sh`, run `layan-glass-configurator --migrate` without sudo before launching.

## Top panel without blur

The package adds **Layan Glass – Top Panel** to every existing top panel across all displays. It skips panels that already have the widget. If Plasma is offline, setup runs at the next login.

Set **Прозрачность верхней панели** (Top panel transparency) to **100%** and click **Применить** (Apply). After upgrading, click Apply even if the value is already 100%.

The widget takes no horizontal space. Below 100%, Plasma restores the normal panel background. Dock and menu blur settings stay unchanged.

## Optional desktop settings

Select **Violet Glass 1.5** in System Settings → Colors & Themes → Window Decorations. The [Aurorae backport](https://github.com/ndrco/Aurorae) is available separately.

- **Application Dashboard** — select [kubuntu-white.svg](icons/kubuntu-white.svg) as the custom icon in the widget settings. The installed file is `/usr/share/layan-glass-configurator/icons/kubuntu-white.svg`.
- **Application Launcher** — select **WhiteSur Kubuntu Violet** in System Settings → Icons and keep the default launcher icon. The theme inherits [WhiteSur-yellow-dark](https://github.com/vinceliuice/WhiteSur-icon-theme). To change only the launcher, select [kubuntu-violet.svg](icons/WhiteSur-Kubuntu-Violet/places/scalable/kubuntu-violet.svg) directly.

## Test and build

Requires Python 3.10+, PyQt6, Bash, dpkg and gzip. The panel test uses Node.js 18+.

```bash
/usr/bin/python3 test_glass.py LayanGlass17
/usr/bin/python3 test_aurorae.py VioletGlass15
node test_panels.js
./build.sh
```

[GPL v3](LICENSE) · [Component licenses](copyright) · [Theme authors](LayanGlass17/AUTHORS)

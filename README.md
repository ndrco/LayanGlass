# Layan Glass Configurator

Layan Glass 1.7 is a macOS-like theme for KDE Plasma 6 inspired by [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde). The included PyQt6 editor adjusts panel and menu transparency, dock corner radius, and the color and size of task indicators.

The theme builds on [Layan KDE](https://github.com/vinceliuice/Layan-kde) with [glass effects by david-x3d](https://github.com/david-x3d/kde-plasma-liquid-glass-theme).

## Installation on Kubuntu 26.04

[Download the .deb package](https://github.com/ndrco/LayanGlass/releases/download/v1.2.0/layan-glass-configurator_1.2.0-1_all.deb) · [English guide](LayanGlass-1.2.0-EN.md) · [Russian guide](LayanGlass-1.2.0-RU.md)

```bash
sudo apt install ./layan-glass-configurator_1.2.0-1_all.deb
layan-glass-configurator
```

## Test and build

Requires Python 3.10+, PyQt6, Bash, dpkg and gzip.

```bash
/usr/bin/python3 test_glass.py LayanGlass17
./build.sh
```

[GPL v3](LICENSE) · [Component licenses](copyright) · [Theme authors](LayanGlass17/AUTHORS)

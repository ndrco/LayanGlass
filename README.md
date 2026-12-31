# Layan Glass Configurator

[Download 1.6.1](https://github.com/ndrco/LayanGlass/releases/tag/v1.6.1) · [English guide](README.en.md) · [Русское руководство](README.ru.md) · [Layan Dock](dock/README.md)

Layan Glass gives KDE Plasma 6 a translucent top panel, menus and dock. Preview transparency, corner radius and task indicators in the configurator, then apply the theme. The package includes the Layan Glass 1.7 Plasma style and Violet Glass 1.5 window decoration.

[![Layan Glass on two displays with the application launcher, Dolphin, Layan Dock and both settings windows](docs/desktop.webp)](docs/desktop.webp)

## New in 1.6.1

- **Layan Dock** is an optional bottom panel for Plasma 6.6. It includes Kickoff, task previews, a trash shortcut and Peek at Desktop. Adjust magnification and reflections, or turn off zoom and bounce for remote sessions.
- **Multiple displays** can have separate docks or share pinned apps and settings. Choose a monitor in the configurator and [link the docks](#dock-synchronization) if you want them to stay in sync.
- **English and Russian** are available in both settings windows. Switching languages preserves your selections.
- The active indicator stays centered after dragging an icon. This release also fixes rounded corners and the Wayland input area after login and resizing.

## Install on Kubuntu 26.04

Download the packages from [the release](https://github.com/ndrco/LayanGlass/releases/tag/v1.6.1). For the theme and configurator alone, install just the first file. For the dock as well, use both packages on **amd64 with Plasma 6.6**.

```bash
sudo apt install ./layan-glass-configurator_1.6.1-1_all.deb ./layan-glass-dock_1.6.1-2_amd64.deb
layan-glass-configurator --check
layan-glass-configurator
```

If Plasma has already loaded an older dock, save your work and sign out and back in after upgrading. Existing docks keep their settings. The configurator adds a blur control to existing top panels automatically.

## Set up Layan Dock

1. Click **Add Dock** and pick the display by its connector. Each dock needs a free bottom edge. Repeat for a second monitor. To target Plasma screen 1 from a terminal, run `layan-glass-configurator --add-dock --screen 1` without sudo.
2. Click the divider → **Pin an application…** and search by name, or drag an app from Kickoff onto the dock. To import pins from a standard panel, open **Configure Layan Dock… → Layan Glass → Copy pinned applications**.
3. Open **Appearance** to adjust icon sizes, spacing and reflections. For a remote desktop, **Layan Glass → Disable zoom and bounce (RDP)** keeps icons still.

## Dock synchronization

Click the divider and open **Configure Layan Dock… → Synchronization**. Enable **Link dock panels**, select the docks and choose a source. **Apply** replaces the selected settings on the other linked docks. Subsequent changes sync both ways.

Pins, their order and appearance sync by default. Turn off pin order to keep the local order and append new pins. Behavior, panel alignment and visibility are optional. The current-screen window filter, height and screen edge stay local. Unlink and apply to keep the last values independently. Shared state is stored in `~/.config/layan-dock-sync.json`.

## Top panel without blur

[Инструкция на русском](docs/top-panel.ru.md)

The package adds **Layan Glass – Top Panel** to every existing top panel across all displays. It skips panels that already have the widget. If Plasma is offline, setup runs at the next login.

Set **Top panel transparency** to **100%** and click **Apply**. After upgrading, click Apply even if the value is already 100%.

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

For both packages on Kubuntu 26.04 amd64, install the build dependencies and run the PlasmaQuick and D-Bus tests.

```bash
sudo apt install $(cat dock/build-deps.txt) python3-pyqt6.qtqml python3-dbus dbus-daemon
./build.sh --with-dock
./dock/tests/run.sh
```

## Credits

The theme builds on [Layan KDE](https://github.com/vinceliuice/Layan-kde), inspired by [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde), with [glass effects by david-x3d](https://github.com/david-x3d/kde-plasma-liquid-glass-theme). Layan Dock builds on [WaveTask](https://github.com/vickoc911/org.vicko.wavetask/tree/9e65abed533c8b255c9df38ac451974d7e92ceba) and KDE Plasma's task manager.

[Dock credits and license](dock/packaging/copyright) · [GPL v3](LICENSE) · [Component licenses](copyright) · [Theme authors](LayanGlass17/AUTHORS)

# Layan Glass Configurator 1.5.1

## Installation and launch

The package includes the Layan Glass 1.7 Plasma style and Violet Glass 1.5 window decoration for KDE Plasma 6 on Kubuntu 26.04. The interface is in Russian.

```bash
sudo apt install ./layan-glass-configurator_1.5.1-1_all.deb
layan-glass-configurator
```

For earlier installations using `install.sh`, run `layan-glass-configurator --migrate` without sudo before the first launch to back up the old launcher as a `.bak` file.

## Top panel without blur

The package adds **Layan Glass – Top Panel** to every existing top panel across all displays. It skips panels that already have the widget. If Plasma is offline, setup runs at the next login.

Set **Прозрачность верхней панели** (Top panel transparency) to **100%** and click **Применить** (Apply). After upgrading, click Apply even if the value is already 100%.

The widget takes no horizontal space. Below 100%, Plasma restores the normal panel background. Dock and menu blur settings stay unchanged.

## Settings

The preview shows changes to transparency, corner radius and task indicators. Panel transparency requires the **Translucent** opacity setting in Plasma.

- **Применить (Apply)** saves the settings to a working copy of the theme and activates it.
- **Сбросить значения (Reset values)** restores the default values in the form.
- **Исходная тема (Original theme)** immediately activates LayanGlass17.

Plasma stores the working copies, `LayanStudioA` and `LayanStudioB`, in `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. Clicking **Apply** overwrites the inactive copy. A full backup includes both folders and their hidden files.

Default transparency is 95% for the top panel and dock and 78% for menus. Active and inactive task indicators measure 16 and 4 units. Existing profiles keep their settings. To use the new defaults, select **Сбросить значения** (Reset values), then **Применить** (Apply).

## Launcher icons

Both icons are optional. The full [WhiteSur-yellow-dark icon theme](https://github.com/vinceliuice/WhiteSur-icon-theme) is available separately.

- **Application Dashboard** — select the white gear in the widget settings using `/usr/share/layan-glass-configurator/icons/kubuntu-white.svg`.
- **Application Launcher** — select **WhiteSur Kubuntu Violet** in System Settings → Icons and keep the default widget icon. The theme inherits WhiteSur-yellow-dark. To change only this widget, select the violet gear at `/usr/share/icons/WhiteSur-Kubuntu-Violet/places/scalable/kubuntu-violet.svg`.

## Violet Glass 1.5 window decoration

Select Violet Glass 1.5 in System Settings → Colors & Themes → Window Decorations and apply it. In Configure Titlebar Buttons, add Keep Above and/or Keep Below. These buttons have matching monochrome arrows and violet checked-state highlights.

The package installs the decoration under `/usr/share/aurorae/themes/VioletGlass15/`. A per-user copy of the same theme in `~/.local/share/aurorae/themes/` (or the corresponding XDG_DATA_HOME) may take precedence. Existing user files and KWin settings are not changed.

On Aurorae v2 6.6.x, the buttons function but might not retain a violet highlight because of [KDE bug 516227](https://bugs.kde.org/show_bug.cgi?id=516227). For the supported Kubuntu 26.04 package, the separately maintained [Aurorae backport](https://github.com/ndrco/Aurorae) is optional and is never installed automatically by LayanGlass. The upstream fix was released in Plasma 6.7.4.

## Diagnostics and help

Both guides are installed in `/usr/share/doc/layan-glass-configurator/` as `README.en.md` and `README.ru.md`.

`layan-glass-configurator --check` checks for the required Plasma commands, the VioletGlass15 resources and SVG generation without changing the active theme.

## Removal

Package removal cleans up automatically added widgets in running Plasma sessions. Remove manually added instances separately. Restore the default widget icons and select Breeze for icons and window decorations. User theme copies remain in place. A separately installed Aurorae package is not removed.

```bash
plasma-apply-desktoptheme default && sudo apt remove layan-glass-configurator
```

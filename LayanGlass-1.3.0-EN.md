# Layan Glass Configurator 1.3.0

## Installation and launch

The package includes the Layan Glass 1.7 Plasma style and Violet Glass 1.5 window decoration for KDE Plasma 6 on Kubuntu 26.04. The interface is in Russian.

```bash
sudo apt install ./layan-glass-configurator_1.3.0-1_all.deb
layan-glass-configurator
```

For earlier installations using `install.sh`, run `layan-glass-configurator --migrate` without sudo to back up the old launcher as a `.bak` file.

## Settings

The preview shows changes to transparency, corner radius and task indicators. Panel transparency requires the **Translucent** opacity setting in Plasma.

- **Применить (Apply)** saves the settings to a working copy of the theme and activates it.
- **Сбросить значения (Reset values)** restores the default values in the form.
- **Исходная тема (Original theme)** immediately activates LayanGlass17.

Plasma stores the working copies, `LayanStudioA` and `LayanStudioB`, in `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. Clicking **Apply** overwrites the inactive copy. A full backup includes both folders and their hidden files.

## Violet Glass 1.5 window decoration

Select Violet Glass 1.5 in System Settings → Colors & Themes → Window Decorations and apply it. In Configure Titlebar Buttons, add Keep Above and/or Keep Below. These buttons have matching monochrome arrows and violet checked-state highlights.

The package installs the decoration under `/usr/share/aurorae/themes/VioletGlass15/`. A per-user copy of the same theme in `~/.local/share/aurorae/themes/` (or the corresponding XDG_DATA_HOME) may take precedence. Existing user files and KWin settings are not changed.

On Aurorae v2 6.6.x, the buttons function but might not retain a violet highlight because of [KDE bug 516227](https://bugs.kde.org/show_bug.cgi?id=516227). For the supported Kubuntu 26.04 package, the separately maintained [Aurorae backport](https://github.com/ndrco/Aurorae) is optional and is never installed automatically by LayanGlass. The upstream fix was released in Plasma 6.7.4.

## Diagnostics

`layan-glass-configurator --check` checks for the required Plasma commands, the VioletGlass15 resources and SVG generation without changing the active theme.

## Removal

Before removing, switch the window decoration to Breeze and run the following command to switch the Plasma style to the default. User theme copies remain in place. A separately installed Aurorae package is not removed.

```bash
plasma-apply-desktoptheme default && sudo apt remove layan-glass-configurator
```

# Layan Glass Configurator 1.2.0

## Installation and launch

The package includes the Layan Glass 1.7 theme for KDE Plasma 6 on Kubuntu 26.04. The interface is in Russian.

```bash
sudo apt install ./layan-glass-configurator_1.2.0-1_all.deb
layan-glass-configurator
```

For earlier installations using `install.sh`, run `layan-glass-configurator --migrate` without sudo to back up the old launcher as a `.bak` file.

## Settings

The preview shows changes to transparency, corner radius and task indicators. Panel transparency requires the **Translucent** opacity setting in Plasma.

- **Применить (Apply)** saves the settings to a working copy of the theme and activates it.
- **Сбросить значения (Reset values)** restores the default values in the form.
- **Исходная тема (Original theme)** immediately activates LayanGlass17.

Plasma stores the working copies, `LayanStudioA` and `LayanStudioB`, in `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. Clicking **Apply** overwrites the inactive copy. A full backup includes both folders and their hidden files.

## Diagnostics

`layan-glass-configurator --check` checks for the required Plasma commands and tests SVG generation without changing the active theme.

## Removal

The following command switches to the default theme before removing the package. User theme copies remain in place.

```bash
plasma-apply-desktoptheme default && sudo apt remove layan-glass-configurator
```

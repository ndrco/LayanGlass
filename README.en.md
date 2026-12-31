# Layan Glass Configurator 1.6.1

## Installation and launch

The package includes the Layan Glass 1.7 Plasma style and Violet Glass 1.5 window decoration for KDE Plasma 6 on Kubuntu 26.04.

```bash
sudo apt install ./layan-glass-configurator_1.6.1-1_all.deb
layan-glass-configurator
```

If the application menu opens version 1.0 or 1.1, run `layan-glass-configurator --check`. The user launcher from `install.sh` can hide the system launcher. Run `layan-glass-configurator --migrate` without sudo to rename the old launcher to a `.bak` file and refresh the menu. Saved profiles are preserved.

## Layan Dock with icon magnification

The optional native widget targets Kubuntu 26.04 amd64 and Plasma 6.6. APT replaces `layan-dock-test`. When upgrading a loaded plugin, save your work and sign out and back in before adding a panel.

```bash
sudo apt install ./layan-glass-configurator_1.6.1-1_all.deb ./layan-glass-dock_1.6.1-2_amd64.deb
```

Choose **English** at the top of the configurator or on the **Layan Glass** page in Dock settings. Both windows share this preference in `~/.config/layan-glass.ini`. Plasma controls the language of its own dialog buttons.

### Add a dock on another monitor

1. Click **Add Dock** in the configurator. With multiple displays, choose the monitor by its number and connector, such as DP-1. You can do this outside Plasma Edit Mode.
2. If the bottom edge is occupied, move the existing panel in Edit Mode and try again. A display with a Layan Dock panel already on it will be skipped.
3. If a Layan Dock desktop widget exists on that screen, the panel copies its settings and pins. Check the new panel before removing the original widget. Existing panels upgrade in place.

From a terminal, run `layan-glass-configurator --add-dock --screen 1` as your regular user to target Plasma screen 1. Screen numbers start at zero and do not indicate physical position. Omitting `--screen` selects the first desktop dock's display on the current activity, falling back to screen 0.

### Pins and preferences

To pin an application without starting it, click the dock separator, select **Pin an application…**, then search by name and press Enter. You can also drag an application launcher from the application menu or a local `.desktop` file from Dolphin onto the application area of the dock.

For a one-time import from a standard panel, open **Layan Glass**, choose the source, click **Copy pinned applications**, then **Apply**. Extra pins stay at the end by default. On the same page, select **Disable zoom and bounce (RDP)** to reduce motion.

Click **Configure Layan Dock…** in the configurator to open the active panel’s widget settings. If there are several dock panels, choose one by screen. If there is only a desktop widget, its settings open instead.

Click the divider to open the dock menu. Hovering only highlights the divider. **Layan Glass** controls panel alignment, visibility and opacity. Ordinary windows go below the panel by default. **Appearance** controls magnification, spacing, reflections and hover highlighting. With reflections enabled, try a panel height of 100. The first button opens Kickoff on the dock’s display and the last toggles Peek at Desktop. The dock reuses the existing Kickoff favorites, or loads its own Kickoff if no panel has one.

To undo setup, remove the new panel in Plasma Edit Mode and run `sudo apt remove layan-glass-dock`. A detailed Russian guide is installed at `/usr/share/doc/layan-glass-dock/README.md`.

## Dock synchronization

Click the divider and open **Configure Layan Dock… → Synchronization**. Enable **Link dock panels**, select at least two docks and choose a source. **Apply** replaces the selected settings on the other linked docks. Subsequent changes sync both ways.

Pins, their order and appearance sync by default. Turn off pin order to keep the local order and append new pins. Behavior, panel alignment and visibility are optional. The current-screen window filter, height and screen edge stay local. Unlink and apply to keep the last values independently. Shared state is stored in `~/.config/layan-dock-sync.json`.

## Top panel without blur

The package adds **Layan Glass – Top Panel** to every existing top panel across all displays. It skips panels that already have the widget. If Plasma is offline, setup runs at the next login.

Set **Top panel transparency** to **100%** and click **Apply**. After upgrading, click Apply even if the value is already 100%.

The widget takes no horizontal space. Below 100%, Plasma restores the normal panel background. Dock and menu blur settings stay unchanged.

## Settings

The preview shows changes to transparency, corner radius and task indicators. Panel transparency requires the **Translucent** opacity setting in Plasma.

- **Apply** saves the settings to a working copy of the theme and activates it.
- **Reset values** restores the default values in the form.
- **Original theme** immediately activates LayanGlass17.

Plasma stores the working copies, `LayanStudioA` and `LayanStudioB`, in `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. Clicking **Apply** overwrites the inactive copy. A full backup includes both folders and their hidden files.

Default transparency is 95% for the top panel and dock and 78% for menus. Active and inactive task indicators measure 16 and 4 units. Existing profiles keep their settings. To use the new defaults, select **Reset values**, then **Apply**.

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

If Layan Dock is installed, remove its panels and package first as described above. Removing the configurator cleans up automatically added top panel widgets in running Plasma sessions. Remove manually added instances separately. Restore the default widget icons and select Breeze for icons and window decorations. User theme copies remain in place. A separately installed Aurorae package is not removed.

```bash
plasma-apply-desktoptheme default && sudo apt remove layan-glass-configurator
```

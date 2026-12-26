# Orange Bricks

![The Orange Bricks desktop: top panel, three tiled windows and dock, all with orange outlines](docs/screenshot.png)

A KDE Plasma 6 setup where everything sits in orange-outlined "bricks" with `[ brackets ]`: the top panel, the dock, and every window. Inspired by PewDiePie's Linux theme.

- **Top panel:** clock, power button, network, Bluetooth, microphone, CPU, RAM, volume, brightness, battery, notifications, tray
- **Dock:** virtual desktops, apps, music controls
- **Windows:** orange borders, even gaps, transparency (85% active, 75% inactive) with blur, automatic tiling

Made on Fedora 45 with Plasma 6.8.4 (Wayland).

## Install these first

They are other people's projects, so they are not included here. The versions are the ones this setup was made with.

| Project | Version | Used for |
|---|---|---|
| [Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer) | 8.3.0 | panel colours and borders |
| [KDE Rounded Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) | 0.11.0 | window borders |
| Better Blur DX | 2.6.0 | blur |
| [Krohnkite](https://codeberg.org/anametologin/Krohnkite) | 0.9.11.1 | automatic tiling |
| YAMIS icons by dirn | | monochrome icons |
| [JetBrainsMonoNL Nerd Font](https://www.nerdfonts.com) | | clock text and symbol |

On Fedora, the two desktop effects come from COPR:

```sh
sudo dnf copr enable infinality/kwin-effects-better-blur-dx
sudo dnf copr enable matinlotfali/KDE-Rounded-Corners
sudo dnf install kwin-effects-better-blur-dx kwin-effect-roundcorners
```

You also need `python3-dbus` for the shortcuts.

## Install

```sh
./install.sh            # everything except the panels
./install.sh --panels   # also adds the four panels
```

The script first copies your current settings to `~/.config/orange-bricks-backup-<date>`. Anything missing from the list above is skipped with a warning. Log out and back in afterwards.

`--panels` adds new panels and leaves yours alone, so remove the old ones yourself. Running it twice adds them twice.

## Adjust it to your screens

The panels are made for a 2560x1440 monitor at 125% (screen 0) and a 2880x1800 laptop at 175% (screen 1).

- **Screens:** `screen` in `panels/panels.json`. Panels for a screen that isn't connected are skipped.
- **Border width:** borders look blurry unless they are a whole number of real pixels. In `panels/colorizer-*.json` the width is *pixels / scaling*: 2 / 1.25 = 1.6 on the monitor and 3 / 1.75 = 1.714 on the laptop. Window borders use 1.65 for both (`OutlineThickness` in `config/kwin.json`).
- **Gaps:** 4px, and panels are 44px high, because multiples of 4 are whole pixels at both 125% and 175%.
- **Dock apps:** `launchers` in `panels/panels.json`.

## Shortcuts

| Keys | Action |
|---|---|
| Meta+arrows | move the window between tiles |
| Meta+Alt+arrows | focus the window in that direction (KDE default) |
| Meta+F | float the window or put it back |
| Meta+\\ | next tiling layout |

The full list is in `config/shortcuts.json`. Keys already used by something else are skipped.

## Good to know

- **Cloning a panel** gives its widgets new IDs, so the power button and tray arrow lose their orange. Use `--panels` instead, or fix the IDs in Panel Colorizer.
- **The panel bricks need a system tray** on the same panel, because they open its popups.
- **Claude's dock icon:** YAMIS has it as `claude.svg`, but the app asks for `claude-desktop`. In the icon folder's `apps/scalable`, run `ln -s claude.svg claude-desktop.svg`.

## What's in here

| Folder | Contents |
|---|---|
| `plasmoids/` | panel bricks, clock, desktop buttons, music controls |
| `kwin-scripts/evengaps/` | keeps a gap around maximized windows |
| `desktoptheme/OrangeBricks/` | Plasma style that draws the dock's bricks |
| `config/` | window effects, tiling, window rules, shortcuts |
| `panels/` | panel layout and colours |
| `tools/` | used by `install.sh` |

## Licence

The widgets and scripts are GPL-3.0-or-later (see `COPYING`). `desktoptheme/OrangeBricks` is based on KDE's Breeze style and is LGPL.

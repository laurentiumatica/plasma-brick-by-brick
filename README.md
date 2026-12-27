# Orange Bricks

![The Orange Bricks desktop: top panel, three tiled windows and dock, all with orange outlines](docs/screenshot.png)

A KDE Plasma 6 setup where everything sits in orange-outlined "bricks" with `[ brackets ]`: the top panel, the dock, and every window. Inspired by PewDiePie's Linux theme.

- **Top panel:** clock, power button, network, Bluetooth, microphone, CPU, RAM, bars that move with the music, volume, brightness, battery, notifications, tray
- **Dock:** virtual desktops, apps, music controls
- **Windows:** orange borders, even gaps, transparency (85% active, 75% inactive) with blur, automatic tiling with a short glide
- **Apps:** buttons, fields, sliders, menus and popups drawn as bricks, no separator lines, the same corners everywhere
- **One colour:** everything follows the accent colour you pick in System Settings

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

Some parts need extra packages. Without them the rest still works:

| Fedora packages | Used for |
|---|---|
| `python3-dbus` | shortcuts |
| `gcc-c++ qt6-qtbase-devel` | building the style for KDE apps |
| `python3-gobject gstreamer1-plugins-good pipewire-gstreamer` | music bars |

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
- **Border width and symbol size:** the panels adjust these to each screen's scaling by themselves. Window borders use 1.65 everywhere (`OutlineThickness` in `config/kwin.json`), which suits 125% and 175%.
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

- **Colour:** the installer sets orange (`#ffaa00`) only if you haven't chosen an accent colour yet.
- **Copying a panel** to another screen works: the copy fixes its own colours and sizes after a second or two.
- **Music bars** move while a media player is playing. A small background service reads what your speakers play, not the microphone, and saves nothing. To turn it off: `systemctl --user disable --now orange-bricks-visualiser.service`.
- **After a big Qt update,** run `app-style/build.sh` again if apps go back to the normal Breeze look.
- **The panel bricks need a system tray** on the same panel, because they open its popups.
- **Claude's dock icon:** YAMIS has it as `claude.svg`, but the app asks for `claude-desktop`. In the icon folder's `apps/scalable`, run `ln -s claude.svg claude-desktop.svg`.

## What's in here

| Folder | Contents |
|---|---|
| `plasmoids/` | panel bricks, clock, desktop buttons, music controls, music bars |
| `kwin-scripts/evengaps/` | keeps a gap around maximized windows |
| `kwin-effects/bricktiles/` | windows glide when the tiling changes |
| `desktoptheme/OrangeBricks/` | Plasma style: dock bricks, popups, buttons, sliders |
| `color-schemes/` | dark colours without separator lines |
| `app-style/` | the style for KDE apps such as Dolphin (C++) |
| `session/` | helpers that sync the accent colour and feed the music bars |
| `config/` | window effects, tiling, window rules, shortcuts |
| `panels/` | panel layout and colours |
| `tools/` | used by `install.sh`; `build_plasma_theme.py` redraws the Plasma style from Breeze |

## Licence

The widgets and scripts are GPL-3.0-or-later (see `COPYING`). `kwin-effects/bricktiles` is based on `kwin4_effect_geometry_change` by Peter Fajdiga (GPL-3.0). `desktoptheme/OrangeBricks` and the colour scheme are based on KDE's Breeze and are LGPL.

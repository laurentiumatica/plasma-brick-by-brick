# Brick by Brick

![The Brick by Brick desktop: top panel, three tiled windows and dock, all outlined in the accent colour](docs/screenshot.png)

![The same desktop on a monitor and a laptop, with System Settings on the laptop](docs/two-displays.png)

A KDE Plasma 6 setup where everything sits in outlined "bricks", in the accent colour you choose, with `[ brackets ]`: the top panel, the dock, and every window. Inspired by PewDiePie's Linux theme.

- **Top panel:** clock, power button, network, Bluetooth, microphone, CPU, RAM, volume, brightness, battery, notifications, tray, and bars that move with the music if you want them
- **Dock:** virtual desktops, apps, music controls
- **Windows:** borders in the accent colour, transparency (85% active, 75% inactive), a small gap around maximized and snapped ones, and blur behind every window or automatic tiling if you want them
- **Apps:** buttons, fields, sliders, menus and popups drawn as bricks, no separator lines, the same corners everywhere
- **One colour:** everything follows the accent colour you pick in System Settings

Made on Fedora 45 with Plasma 6.8.4 (Wayland).

## Install these first

They are other people's projects, so they are not included here. The versions are the ones this setup was made with.

| Project | Version | Used for |
|---|---|---|
| [Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer) | 8.3.0 | panel colours and borders |
| [KDE Rounded Corners](https://github.com/matinlotfali/KDE-Rounded-Corners) | 0.11.0 | window borders |
| Better Blur DX | 2.6.0 | blur behind every window, optional |
| [Krohnkite](https://codeberg.org/anametologin/Krohnkite) | 0.9.11.1 | automatic tiling, optional |
| YAMIS icons by dirn | | monochrome icons |
| [JetBrainsMonoNL Nerd Font](https://www.nerdfonts.com) | | clock text and symbol |

On Fedora, KDE Rounded Corners comes from COPR:

```sh
sudo dnf copr enable matinlotfali/KDE-Rounded-Corners
sudo dnf install kwin-effect-roundcorners
```

Some parts need extra packages. Without them the rest still works:

| Fedora packages | Used for |
|---|---|
| `python3-dbus` | automatic tiling |
| `gcc-c++ qt6-qtbase-devel` | building the style for KDE apps |
| `python3-gobject gstreamer1-plugins-good pipewire-gstreamer` | music bars, optional |

## Install

```sh
./install.sh                # everything except the optional parts below
./install.sh --panels       # also adds the four panels
./install.sh --tiling       # also switches on automatic tiling
./install.sh --music-bars   # also adds bars to the top panel that move with the music
./install.sh --better-blur  # also blurs what is behind every window
./install.sh --pick         # only installs the parts, so you can choose them in System Settings
```

All of these except `--pick` can be used together.

The script first copies your current settings to `~/.config/brick-by-brick-backup-<date>`. Anything missing from the list above is skipped with a warning. Log out and back in afterwards.

`--panels` adds new panels and leaves yours alone, so remove the old ones yourself. Running it twice adds them twice.

If you installed this theme under its old name, Orange Bricks, run `./install.sh` again. It carries your settings over and moves the old files into the backup folder.

## Use it as a global theme

After `./install.sh --pick`, log out and back in. Then in **System Settings > Colours & Themes**:

- **Global Theme > Brick by Brick** applies everything at once. Tick the desktop layout option to get the panels too; this replaces your current panels.
- Or choose single parts on their own pages: **Colours**, **Application Style**, **Plasma Style**, **Icons** (YAMIS), **Splash Screen**. The wallpaper is on the **Wallpaper** page.

The first install fetches Panel Colorizer and the YAMIS icons from the KDE Store. Window borders, transparency, gaps, Better Blur and tiling can't be part of a KDE global theme, so those need `./install.sh`.

`tools/package.sh` packs each part into `dist/`, for the KDE Store or for "Install from File". The application style is compiled, so it always needs the installer.

## Adjust it to your screens

The panels are made for a 2560x1440 monitor at 125% (screen 0) and a 2880x1800 laptop at 175% (screen 1).

- **Screens:** `screen` in `panels/panels.json`. Panels for a screen that isn't connected are skipped.
- **Border width and symbol size:** the panels adjust these to each screen's scaling by themselves. Window borders use 1.65 everywhere (`OutlineThickness` in `config/kwin.json`), which suits 125% and 175%.
- **Gaps:** 4px around maximized and snapped windows, and between tiles (`Gap` in `config/kwin.json`, `screenGap...` in `config/tiling.json`), and panels are 44px high, because multiples of 4 are whole pixels at both 125% and 175%.
- **Dock apps:** `launchers` in `panels/panels.json`.

## Automatic tiling

Off by default: KDE manages the windows as usual, and you can drag one to a screen edge or press Meta+arrows to snap it. With tiling on, [Krohnkite](https://codeberg.org/anametologin/Krohnkite) arranges the windows for you, with even gaps and a soft fade. It has to guess which windows are popups, and in some apps it guesses wrong.

Install Krohnkite first, then switch at any time, without logging out:

```sh
python3 tools/tiling.py on
python3 tools/tiling.py off
```

Installing again keeps your choice. Earlier versions of this theme always switched tiling on, so use `off` if you don't want it.

| Keys | With tiling on |
|---|---|
| Meta+arrows | move the window between tiles |
| Meta+Alt+arrows | focus the window in that direction (KDE default) |
| Meta+F | float the window or put it back |
| Meta+\\ | next tiling layout |

The full list is in `config/shortcuts.json`. Keys already used by something else are skipped.

## Better Blur

Off by default. KDE's own blur only works behind windows that ask for it, such as the panels, so the wallpaper shows sharply through most apps. Better Blur DX blurs what is behind every window, which makes text easier to read over a busy background. Over a dark wallpaper it can make windows look almost solid.

Install it first (on Fedora, from COPR), then switch at any time:

```sh
sudo dnf copr enable infinality/kwin-effects-better-blur-dx
sudo dnf install kwin-effects-better-blur-dx
python3 tools/better_blur.py on
python3 tools/better_blur.py off
```

Installing again keeps your choice. Earlier versions of this theme always switched Better Blur on, so use `off` if you don't want it.

## Music bars

Off by default. They sit in the middle of the top panel and move while a media player is playing. A small background service (about 25 MB of memory) reads what your speakers play, not the microphone, and saves nothing.

```sh
python3 tools/music_bars.py on
python3 tools/music_bars.py off
```

The panels restart for a moment. Installing again keeps your choice. Earlier versions of this theme always added the bars, so use `off` if you don't want them.

## Good to know

- **Colour:** it uses your accent colour. If you have not chosen one, it starts in orange (`#ffaa00`).
- **New panels:** with the Brick by Brick Plasma style active, right-click the desktop > **Add Panel > Default Panel** makes a brick dock, or a brick top panel if there is a dock already. **Brick by Brick Top Panel** and **Brick by Brick Dock** are in the same menu. With any other style, Default Panel is KDE's own.
- **Krohnkite:** switching the tiling on makes small changes to your copy of Krohnkite: the binary tree splits the biggest tile, windows too big for a tile float, and the drag preview follows the accent colour. Updating Krohnkite removes them; `python3 tools/patch_krohnkite.py` puts them back and `--undo` takes them out.
- **Terminals** can have their own transparency on top of the 85/75. In Konsole, set the colour scheme's transparency to 0% to match the other windows.
- **Copying a panel** to another screen works: the copy fixes its own colours and sizes after a second or two.
- **After a big Qt update,** run `app-style/build.sh` again if apps go back to the normal Breeze look.
- **The panel bricks need a system tray** on the same panel, because they open its popups.
- **Claude's dock icon:** YAMIS has it as `claude.svg`, but the app asks for `claude-desktop`. In the icon folder's `apps/scalable`, run `ln -s claude.svg claude-desktop.svg`.

## What's in here

| Folder | Contents |
|---|---|
| `plasmoids/` | panel bricks, clock, desktop buttons, music controls, music bars (optional) |
| `kwin-scripts/evengaps/` | keeps a gap around maximized and snapped windows; with tiling on, it also tiles them again when another window opens, and floats apps too big for their tile |
| `tools/patch_krohnkite.py` | the changes to Krohnkite |
| `tools/tiling.py` | switches automatic tiling on or off |
| `tools/music_bars.py` | switches the music bars on or off |
| `tools/better_blur.py` | switches between Better Blur and KDE's own blur |
| `tools/install_panel_templates.py` | the panels in the Add Panel menu |
| `kwin-effects/bricktiles/` | for tiling: windows fade in softly when it changes |
| `desktoptheme/BrickByBrick/` | Plasma style: dock bricks, popups, buttons, sliders |
| `global-theme/`, `wallpapers/` | the global theme with its splash screen, and the wallpaper |
| `color-schemes/` | dark colours without separator lines |
| `app-style/` | the style for KDE apps such as Dolphin (C++) |
| `session/` | helpers that sync the accent colour and feed the optional music bars |
| `config/` | window effects, Better Blur, tiling, window rules, shortcuts |
| `panels/` | panel layout and colours |
| `tools/` | used by `install.sh`; `build_plasma_theme.py` redraws the Plasma style from Breeze |

## Licence

The widgets and scripts are GPL-3.0-or-later (see `COPYING`). `kwin-effects/bricktiles` is based on `kwin4_effect_geometry_change` by Peter Fajdiga (GPL-3.0). `desktoptheme/BrickByBrick` and the colour scheme are based on KDE's Breeze and are LGPL. The wallpaper is CC-BY-SA-4.0.

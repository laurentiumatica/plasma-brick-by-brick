#!/usr/bin/env bash
# Installs the Brick by Brick setup for KDE Plasma 6.
#   ./install.sh                widgets, styles, colours, window borders, transparency, gaps
#   ./install.sh --panels       the same, plus four new panels (existing panels are kept)
#   ./install.sh --tiling       the same, plus automatic tiling (needs Krohnkite)
#   ./install.sh --music-bars   the same, plus bars in the top panel that move with the music
#   ./install.sh --better-blur  the same, plus Better Blur behind every window (needs Better Blur DX)
#   ./install.sh --pick         only installs the parts; choose them yourself in System Settings
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
panels=no
tiling=no
music=no
blur=no
pick=no
for option in "$@"; do
    case "$option" in
        --panels) panels=yes ;;
        --tiling) tiling=yes ;;
        --music-bars) music=yes ;;
        --better-blur) blur=yes ;;
        --pick) pick=yes ;;
        *) sed -n '2,8p' "$0"; exit 1 ;;
    esac
done
if [ "$pick" = yes ] && [ "$panels$tiling$music$blur" != nononono ]; then
    echo "--pick changes no settings, so it does not go together with --panels, --tiling, --music-bars or --better-blur" >&2
    exit 1
fi

config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
warn() { echo "  ! $*" >&2; }
for c in kpackagetool6 kwriteconfig6 plasma-apply-desktoptheme python3; do
    command -v "$c" >/dev/null || { echo "Missing command: $c" >&2; exit 1; }
done
qdbus=""
for c in qdbus-qt6 qdbus6; do command -v "$c" >/dev/null && { qdbus=$c; break; }; done
[ -n "$qdbus" ] || { echo "Missing command: qdbus-qt6 or qdbus6" >&2; exit 1; }

start_helpers() {
    echo "Starting the accent colour helper"
    cp session/sync-accent.sh "$data/brick-by-brick/"
    cp session/brick-by-brick-accent.* "$config/systemd/user/"
    rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/brick-by-brick-accent" # so the colour is copied again
    "$data/brick-by-brick/sync-accent.sh" >/dev/null || warn "the accent colour was not copied everywhere; log out and back in"
    if systemctl --user daemon-reload; then
        systemctl --user enable --now brick-by-brick-accent.path 2>/dev/null || warn "could not start the accent colour helper"
    else
        warn "systemd is not available: the accent colour helper will not run"
    fi
    python3 tools/music_bars.py update || warn "the music bars were not updated"
}

backup="$config/brick-by-brick-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
for f in kwinrc kwinrulesrc kglobalshortcutsrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc plasmarc kdeglobals breezerc dolphinrc gtk-3.0/gtk.css gtk-4.0/gtk.css; do
    if [ -f "$config/$f" ]; then (cd "$config" && cp -p --parents "$f" "$backup/"); fi
done
echo "Backup of your current settings: $backup"

# The theme was called Orange Bricks before: carry its settings over, and keep its files in the backup
move_from_old_name() {
    local old=() f keep_style=no new_style="$HOME/.local/lib/qt6/plugins/styles/brickbybrick.so"
    for f in "$data"/{orange-bricks,color-schemes/OrangeBricks.colors,plasma/look-and-feel/OrangeBricks,plasma/desktoptheme/OrangeBricks} \
        "$data"/plasma/layout-templates/orangebricks.{toppanel,dock} "$config"/systemd/user/orange-bricks-{accent.path,accent.service,visualiser.service} \
        "${XDG_STATE_HOME:-$HOME/.local/state}/orange-bricks-accent"; do
        if [ -e "$f" ]; then old+=("$f"); fi
    done
    [ ${#old[@]} -gt 0 ] || return 0
    echo "Moving from the old name, Orange Bricks"
    # A desktop can still point at the old wallpaper
    grep -qs "wallpapers/OrangeBricks" "$config/plasma-org.kde.plasma.desktop-appletsrc" || old+=("$data/wallpapers/OrangeBricks")
    if [ -f "$new_style" ]; then
        old+=("$HOME/.local/lib/qt6/plugins/styles/orangebricks.so" "$data/kstyle/themes/orangebricks.themerc" "$config/plasma-workspace/env/orangebricks.sh")
    else
        keep_style=yes # the new one could not be built
    fi
    mkdir -p "$backup/orange-bricks/settings"
    [ ! -d "$config/kdedefaults" ] || cp -r "$config/kdedefaults" "$backup/orange-bricks/settings/"
    [ ! -f "$config/ksplashrc" ] || cp "$config/ksplashrc" "$backup/orange-bricks/settings/"
    for f in kdeglobals plasmarc ksplashrc dolphinrc gtk-3.0/gtk.css gtk-4.0/gtk.css kdedefaults/{kdeglobals,plasmarc,ksplashrc,package}; do
        [ -f "$config/$f" ] && [ ! -L "$config/$f" ] || continue
        if [ "$keep_style" = yes ]; then
            sed -i '/^widgetStyle=/!s/OrangeBricks/BrickByBrick/g; s/Orange Bricks/Brick by Brick/g' "$config/$f"
        else
            sed -i 's/OrangeBricks/BrickByBrick/g; s/Orange Bricks/Brick by Brick/g' "$config/$f"
        fi
    done
    # The running music helper is left alone: the panel uses it until the next login
    systemctl --user disable orange-bricks-visualiser.service >/dev/null 2>&1 || true
    systemctl --user disable --now orange-bricks-accent.path >/dev/null 2>&1 || true
    for f in "${old[@]}"; do
        [ -e "$f" ] || continue
        # Several of them have the same name, so keep the folders
        mkdir -p "$backup/orange-bricks$(dirname "${f#"$HOME"}")"
        mv "$f" "$backup/orange-bricks${f#"$HOME"}"
    done
    if [ "$(kreadconfig6 --file plasmarc --group Theme --key name)" = BrickByBrick ]; then
        plasma-apply-desktoptheme BrickByBrick >/dev/null || true
    fi
}

echo "Installing widgets"
package() { # type, folder
    kpackagetool6 -t "$1" -u "$2" >/dev/null 2>&1 || kpackagetool6 -t "$1" -i "$2" >/dev/null || warn "could not install $2"
}
for p in plasmoids/*; do
    [ "$p" = plasmoids/local.visualbricks ] || package Plasma/Applet "$p" # the music bars are optional, see tools/music_bars.py
done
python3 tools/install_panel_templates.py || warn "the panels were not added to the Add Panel menu"
package KWin/Script kwin-scripts/evengaps
# This one only helps the tiling: updated if it is there already
if [ "$tiling" = yes ] || [ -d "$data/kwin/effects/bricktiles" ]; then package KWin/Effect kwin-effects/bricktiles; fi
mkdir -p "$data/plasma/desktoptheme"
cp -r desktoptheme/BrickByBrick "$data/plasma/desktoptheme/"
[ "$pick" = yes ] || plasma-apply-desktoptheme BrickByBrick >/dev/null || warn "could not switch to the Brick by Brick style"

echo "Installing colours and the style for KDE apps"
mkdir -p "$data/color-schemes" "$data/wallpapers" "$data/kstyle/themes" "$data/brick-by-brick" "$config/systemd/user" "$config/plasma-workspace/env"
cp color-schemes/BrickByBrick.colors "$data/color-schemes/"
cp -r wallpapers/BrickByBrick "$data/wallpapers/"
[ "$pick" = yes ] || plasma-apply-colorscheme BrickByBrick >/dev/null || warn "could not switch to the Brick by Brick colours"
if app-style/build.sh "$HOME/.local/lib/qt6/plugins/styles" >"$backup/app-style.log" 2>&1; then
    cp session/brickbybrick.sh "$config/plasma-workspace/env/"
    cp app-style/brickbybrick.themerc "$data/kstyle/themes/"
    if [ "$pick" = no ]; then
        kwriteconfig6 --group KDE --key widgetStyle BrickByBrick
        kwriteconfig6 --group KDE --key frameContrast 0
        # Dolphin can keep its own choice of style, which would win
        if [ -n "$(kreadconfig6 --file dolphinrc --group KDE --key widgetStyle)" ]; then
            kwriteconfig6 --file dolphinrc --group KDE --key widgetStyle BrickByBrick
        fi
    fi
else
    warn "could not build the style for KDE apps (needs g++ and the Qt 6 headers); see $backup/app-style.log"
fi
echo "Installing the global theme (this can fetch Panel Colorizer and the icons from the KDE Store)"
if ! kpackagetool6 -t Plasma/LookAndFeel -u global-theme/BrickByBrick >/dev/null 2>&1 && ! kpackagetool6 -t Plasma/LookAndFeel -i global-theme/BrickByBrick >/dev/null 2>&1; then
    # Refused when the KDE Store cannot be reached; the theme itself does not need it
    mkdir -p "$data/plasma/look-and-feel"
    cp -r global-theme/BrickByBrick "$data/plasma/look-and-feel/"
    [ -d "$data/plasma/plasmoids/luisbocanegra.panel.colorizer" ] || warn "Panel Colorizer could not be fetched; install it from the KDE Store"
fi

move_from_old_name

if [ "$pick" = yes ]; then
    start_helpers
    echo "Done. Log out and back in, then choose Brick by Brick in System Settings: Global Theme for everything,"
    echo "or Colours, Application Style, Plasma Style, Icons, Splash Screen and Wallpaper one by one."
    echo "Window borders, transparency and gaps are not part of a global theme: run ./install.sh for those."
    exit 0
fi

for f in gtk-3.0/gtk.css gtk-4.0/gtk.css; do
    if [ -L "$config/$f" ]; then warn "$f is a link, left as it is"; continue; fi
    if ! grep -qs "Brick by Brick" "$config/$f"; then
        mkdir -p "$(dirname "$config/$f")"
        { [ ! -s "$config/$f" ] || echo; cat config/gtk.css; } >>"$config/$f"
    fi
done

echo "Applying settings"
[ -f "$config/breezerc" ] || cp config/breezerc "$config/breezerc"
kwriteconfig6 --file breezerc --group Common --key ShadowSize ShadowNone # shadows would fall onto the next screen
python3 tools/apply_settings.py
"$qdbus" org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || warn "KWin did not reload; log out and back in"
"$qdbus" org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript evengaps >/dev/null 2>&1 || true # it may be an older version
"$qdbus" org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null 2>&1 || true
if [ "$tiling" = yes ]; then
    python3 tools/tiling.py on --no-backup || warn "automatic tiling was not switched on; see README"
fi
if [ "$blur" = yes ]; then
    python3 tools/better_blur.py on --no-backup || warn "Better Blur was not switched on; see README"
fi

if [ -d "$data/icons/YAMIS" ] || [ -d "$HOME/.icons/YAMIS" ] || [ -d /usr/share/icons/YAMIS ]; then
    for c in /usr/libexec/plasma-changeicons /usr/lib/plasma-changeicons /usr/lib/*/libexec/plasma-changeicons; do
        if [ -x "$c" ]; then "$c" YAMIS || warn "could not switch icons"; break; fi
    done
else
    warn "YAMIS icons not found, icons left as they are"
fi

if [ "$panels" = yes ]; then
    echo "Adding panels"
    python3 tools/apply_panels.py "$qdbus"
fi
start_helpers
if [ "$music" = yes ]; then
    echo "Adding the music bars"
    python3 tools/music_bars.py on --no-backup || warn "the music bars were not added; see README"
fi
echo "Done. Log out and back in to finish."

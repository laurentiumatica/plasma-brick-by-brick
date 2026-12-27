#!/usr/bin/env bash
# Installs the Orange Bricks setup for KDE Plasma 6.
#   ./install.sh            widgets, styles, colours, window borders, blur, tiling, shortcuts
#   ./install.sh --panels   the same, plus four new panels (existing panels are kept)
#   ./install.sh --pick     only installs the parts; choose them yourself in System Settings
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
panels=no
pick=no
case "${1:-}" in
    "") ;;
    --panels) panels=yes ;;
    --pick) pick=yes ;;
    *) sed -n '2,5p' "$0"; exit 1 ;;
esac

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
    echo "Starting the accent colour and music helpers"
    cp session/sync-accent.sh session/visualiser.py "$data/orange-bricks/"
    cp session/orange-bricks-* "$config/systemd/user/"
    rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/orange-bricks-accent" # so the colour is copied again
    "$data/orange-bricks/sync-accent.sh" >/dev/null || warn "the accent colour was not copied everywhere; log out and back in"
    if ! gst-inspect-1.0 spectrum >/dev/null 2>&1 || ! gst-inspect-1.0 pipewiresrc >/dev/null 2>&1 || ! python3 -c 'import gi; gi.require_version("Gst", "1.0")' 2>/dev/null; then
        warn "GStreamer parts are missing, so the music bars will not move; see README"
    fi
    if systemctl --user daemon-reload; then
        systemctl --user enable --now orange-bricks-accent.path 2>/dev/null || warn "could not start the accent colour helper"
        systemctl --user enable orange-bricks-visualiser.service 2>/dev/null || true
        systemctl --user restart orange-bricks-visualiser.service || warn "could not start the music helper"
    else
        warn "systemd is not available: the accent colour and music helpers will not run"
    fi
}

backup="$config/orange-bricks-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
for f in kwinrc kwinrulesrc kglobalshortcutsrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc plasmarc kdeglobals breezerc dolphinrc gtk-3.0/gtk.css gtk-4.0/gtk.css; do
    if [ -f "$config/$f" ]; then (cd "$config" && cp -p --parents "$f" "$backup/"); fi
done
echo "Backup of your current settings: $backup"

echo "Installing widgets"
package() { # type, folder
    kpackagetool6 -t "$1" -u "$2" >/dev/null 2>&1 || kpackagetool6 -t "$1" -i "$2" >/dev/null || warn "could not install $2"
}
for p in plasmoids/*; do package Plasma/Applet "$p"; done
package KWin/Script kwin-scripts/evengaps
package KWin/Effect kwin-effects/bricktiles
mkdir -p "$data/plasma/desktoptheme"
cp -r desktoptheme/OrangeBricks "$data/plasma/desktoptheme/"
[ "$pick" = yes ] || plasma-apply-desktoptheme OrangeBricks >/dev/null || warn "could not switch to the Orange Bricks style"

echo "Installing colours and the style for KDE apps"
mkdir -p "$data/color-schemes" "$data/wallpapers" "$data/kstyle/themes" "$data/orange-bricks" "$config/systemd/user" "$config/plasma-workspace/env"
cp color-schemes/OrangeBricks.colors "$data/color-schemes/"
cp -r wallpapers/OrangeBricks "$data/wallpapers/"
[ "$pick" = yes ] || plasma-apply-colorscheme OrangeBricks >/dev/null || warn "could not switch to the Orange Bricks colours"
if app-style/build.sh "$HOME/.local/lib/qt6/plugins/styles" >"$backup/app-style.log" 2>&1; then
    cp session/orangebricks.sh "$config/plasma-workspace/env/"
    cp app-style/orangebricks.themerc "$data/kstyle/themes/"
    if [ "$pick" = no ]; then
        kwriteconfig6 --group KDE --key widgetStyle OrangeBricks
        kwriteconfig6 --group KDE --key frameContrast 0
        # Dolphin can keep its own choice of style, which would win
        if [ -n "$(kreadconfig6 --file dolphinrc --group KDE --key widgetStyle)" ]; then
            kwriteconfig6 --file dolphinrc --group KDE --key widgetStyle OrangeBricks
        fi
    fi
else
    warn "could not build the style for KDE apps (needs g++ and the Qt 6 headers); see $backup/app-style.log"
fi
echo "Installing the global theme (this can fetch Panel Colorizer and the icons from the KDE Store)"
if ! kpackagetool6 -t Plasma/LookAndFeel -u global-theme/OrangeBricks >/dev/null 2>&1 && ! kpackagetool6 -t Plasma/LookAndFeel -i global-theme/OrangeBricks >/dev/null 2>&1; then
    # Refused when the KDE Store cannot be reached; the theme itself does not need it
    mkdir -p "$data/plasma/look-and-feel"
    cp -r global-theme/OrangeBricks "$data/plasma/look-and-feel/"
    [ -d "$data/plasma/plasmoids/luisbocanegra.panel.colorizer" ] || warn "Panel Colorizer could not be fetched; install it from the KDE Store"
fi

if [ "$pick" = yes ]; then
    start_helpers
    echo "Done. Log out and back in, then choose Orange Bricks in System Settings: Global Theme for everything,"
    echo "or Colours, Application Style, Plasma Style, Icons, Splash Screen and Wallpaper one by one."
    echo "Window borders, blur, tiling and shortcuts are not part of a global theme: run ./install.sh for those."
    exit 0
fi

for f in gtk-3.0/gtk.css gtk-4.0/gtk.css; do
    if [ -L "$config/$f" ]; then warn "$f is a link, left as it is"; continue; fi
    if ! grep -qs "Orange Bricks" "$config/$f"; then
        mkdir -p "$(dirname "$config/$f")"
        { [ ! -s "$config/$f" ] || echo; cat config/gtk.css; } >>"$config/$f"
    fi
done

echo "Applying settings"
[ -f "$config/breezerc" ] || cp config/breezerc "$config/breezerc"
python3 tools/apply_settings.py
"$qdbus" org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || warn "KWin did not reload; log out and back in"
sleep 2
python3 tools/apply_shortcuts.py || warn "shortcuts were not set; see README"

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
echo "Done. Log out and back in to finish."

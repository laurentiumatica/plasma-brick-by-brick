#!/usr/bin/env bash
# Installs the Orange Bricks setup for KDE Plasma 6.
#   ./install.sh            widgets, style, window borders, blur, tiling, shortcuts
#   ./install.sh --panels   the same, plus four new panels (existing panels are kept)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
panels=no
case "${1:-}" in
    "") ;;
    --panels) panels=yes ;;
    *) sed -n '2,4p' "$0"; exit 1 ;;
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

backup="$config/orange-bricks-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup"
for f in kwinrc kwinrulesrc kglobalshortcutsrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc plasmarc kdeglobals breezerc; do
    if [ -f "$config/$f" ]; then cp -p "$config/$f" "$backup/"; fi
done
echo "Backup of your current settings: $backup"

echo "Installing widgets"
package() { # type, folder
    kpackagetool6 -t "$1" -u "$2" >/dev/null 2>&1 || kpackagetool6 -t "$1" -i "$2" >/dev/null || warn "could not install $2"
}
for p in plasmoids/*; do package Plasma/Applet "$p"; done
package KWin/Script kwin-scripts/evengaps
mkdir -p "$data/plasma/desktoptheme"
cp -r desktoptheme/OrangeBricks "$data/plasma/desktoptheme/"
plasma-apply-desktoptheme OrangeBricks >/dev/null || warn "could not switch to the Orange Bricks style"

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
echo "Done. Log out and back in to finish."

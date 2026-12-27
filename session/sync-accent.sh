#!/usr/bin/env bash
# Copies KDE's accent colour to the window borders, which cannot follow it on their own.
set -euo pipefail
qdbus="$(command -v qdbus-qt6 || command -v qdbus6)"
rgb="$(kreadconfig6 --file kdeglobals --group Colors:View --key DecorationFocus)"
[[ "$rgb" =~ ^([0-9]{1,3}),([0-9]{1,3}),([0-9]{1,3})$ ]] || exit 0
hex="$(printf '#%02x%02x%02x' "${BASH_REMATCH[@]:1}")"
state="${XDG_STATE_HOME:-$HOME/.local/state}/brick-by-brick-accent"
[ "$(cat "$state" 2>/dev/null)" = "$hex" ] && exit 0
for key in OutlineColor InactiveOutlineColor; do
    kwriteconfig6 --file kwinrc --group Round-Corners --key "$key" "$rgb"
done
"$qdbus" org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect kwin4_effect_shapecorners
# KDE announces a new accent just before it is saved, so running apps can pick up the old one.
# This script runs after the save: announce it again.
dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:0 int32:0
mkdir -p "$(dirname "$state")"
echo "$hex" > "$state"

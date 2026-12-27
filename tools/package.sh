#!/usr/bin/env bash
# Packs every part into dist/, ready for the KDE Store or for "Install from File" in System Settings.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
python3 tools/build_layout.py
rm -rf dist
mkdir -p dist
pack() { tar --owner=0 --group=0 -czf "dist/$1.tar.gz" -C "$2" "$3"; }
pack orange-bricks-global-theme global-theme OrangeBricks
pack orange-bricks-plasma-style desktoptheme OrangeBricks
pack orange-bricks-wallpaper wallpapers OrangeBricks
pack orange-bricks-tiling-glide kwin-effects bricktiles
pack orange-bricks-even-gaps kwin-scripts evengaps
cp color-schemes/OrangeBricks.colors dist/
for p in plasmoids/*; do
    (cd "$p" && python3 -m zipfile -c "$OLDPWD/dist/$(basename "$p").plasmoid" metadata.json contents)
done
ls dist

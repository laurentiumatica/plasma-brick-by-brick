#!/usr/bin/env bash
# Builds the style for KDE apps. Needs g++ and the Qt 6 headers (Fedora: qt6-qtbase-devel).
#   QT_INCLUDE and QT_LIBEXEC can point to headers and moc in another place.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
query() { qtpaths6 --query "$1" 2>/dev/null || echo "$2"; }
inc="${QT_INCLUDE:-$(query QT_INSTALL_HEADERS /usr/include/qt6)}"
libexec="${QT_LIBEXEC:-$(query QT_INSTALL_LIBEXECS /usr/lib64/qt6/libexec)}"
out="${1:-$HOME/.local/lib/qt6/plugins/styles}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
flags=(-I"$inc" -I"$inc/QtCore" -I"$inc/QtGui" -I"$inc/QtWidgets")
"$libexec/moc" "${flags[@]}" brickbybrick.cpp -o "$tmp/brickbybrick.moc"
mkdir -p "$out"
g++ -std=c++20 -O2 -fPIC -shared -DQT_PLUGIN -DQT_NO_DEBUG -Wall -Wextra "${flags[@]}" -I"$tmp" brickbybrick.cpp \
    -l:libQt6Widgets.so.6 -l:libQt6Gui.so.6 -l:libQt6Core.so.6 -o "$tmp/brickbybrick.so"
mv "$tmp/brickbybrick.so" "$out/brickbybrick.so"
echo "Built $out/brickbybrick.so"

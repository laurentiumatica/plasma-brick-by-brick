#!/usr/bin/env python3
"""Improve the installed copy of Krohnkite (MIT licence) for Brick by Brick.

 - binary tree: a new window splits the biggest tile with room for it, not always the last used one,
   and in the direction where both windows fit
 - every layout: a window that cannot fit in its tile floats in the middle of the screen, instead of
   covering its neighbours
 - the preview shown while dragging a window follows KDE's accent colour

Changes all files or none, and keeps the originals next to them as *.orig.
Updating Krohnkite removes the changes: run this again (install.sh does it too).
Usage: patch_krohnkite.py [--undo] [krohnkite folder]
"""
import os
import sys
from pathlib import Path

MARK = "Brick by Brick patch 1"
MARKS = ("Brick by Brick patch", "Orange Bricks patch")  # any version, and the theme's old name
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")

SCRIPT = [
    # Binary tree: choose the tile to split by free room
    ("""            let anchorId = lastInserted;
            if (anchorId === null || !metrics.has(anchorId)) {
                const anchor = this.pickAnchor(tileables, metrics);
                anchorId = anchor !== null ? anchor.id : null;
            }
""", """            const anchorId = this.roomiestAnchor(tileables, tileable, area, gap, metrics);
"""),
    ("""    pickAnchor(tileables, metrics) {
""", """    roomiestAnchor(tileables, added, area, gap, metrics) {
        const rects = this.tree.geometry(area, gap, metrics);
        let best = null;
        for (const tileable of tileables) {
            const rect = rects.get(tileable.id);
            if (rect === undefined)
                continue;
            const a = tileable.minSize, b = added.minSize;
            const fits = (rect.width >= a.width + b.width + gap && rect.height >= Math.max(a.height, b.height)) ||
                (rect.height >= a.height + b.height + gap && rect.width >= Math.max(a.width, b.width));
            const size = rect.width * rect.height;
            // Tiles of about the same size count as equal: then the last used one is split
            if (best === null || (fits && !best.fits) || (fits === best.fits &&
                (size > best.size * 1.05 || (size > best.size * 0.95 && tileable.focusTime > best.time))))
                best = { id: tileable.id, fits, size, time: tileable.focusTime };
        }
        return best !== null ? best.id : null;
    }
    pickAnchor(tileables, metrics) {
"""),
    # Binary tree: split the long side, unless only the other direction has room
    ("""    hasPresent(node, metrics) {
""", """    pickDir(node, area, gap, metrics) {
        const fits = (dir) => {
            node.dir = dir;
            return this.minLength(node, "x", gap, metrics) <= area.width && this.minLength(node, "y", gap, metrics) <= area.height;
        };
        const long = area.width >= area.height ? "h" : "v";
        const short = long === "h" ? "v" : "h";
        return !fits(long) && fits(short) ? short : long;
    }
    hasPresent(node, metrics) {
"""),
    # All layouts: float only the window that does not fit
    ("""            layoutApply();
            if ((CONFIG.unfitGreater || CONFIG.unfitLess) &&
""", """            layoutApply();
            if (["onWindowResize", "onWindowResizeOver"].indexOf(reason) < 0) {
                const unfit = (tile) => tile.state === WindowState.Tiled &&
                    (tile.minSize.width > tile.geometry.width + 2 || tile.minSize.height > tile.geometry.height + 2);
                const room = screenData.workingArea;
                while (screenData.tileables.length > 1) {
                    // Also when one demanding app squeezes the others into slivers
                    const cramped = screenData.tileables.some((tile) => tile.geometry.width < 240 || tile.geometry.height < 200);
                    const greedy = (tile) => cramped && tile.state === WindowState.Tiled &&
                        ((tile.minSize.width > room.width * 0.4 && tile.geometry.width <= tile.minSize.width + 2) ||
                            (tile.minSize.height > room.height * 0.5 && tile.geometry.height <= tile.minSize.height + 2));
                    const tile = screenData.tileables.filter((tile) => unfit(tile) || greedy(tile))
                        .sort((a, b) => b.minSize.width * b.minSize.height - a.minSize.width * a.minSize.height)[0];
                    if (tile === undefined)
                        break;
                    const now = tile.actualGeometry;
                    const width = Math.min(room.width, Math.max(tile.minSize.width, Math.min(now.width, Math.round(room.width * 0.6))));
                    const height = Math.min(room.height, Math.max(tile.minSize.height, Math.min(now.height, Math.round(room.height * 0.7))));
                    tile.floatInPlace();
                    tile.floatGeometry = new Rect(Math.round(room.x + (room.width - width) / 2), Math.round(room.y + (room.height - height) / 2), width, height);
                    screenData.tileables = screenData.tileables.filter((other) => other !== tile);
                    layoutApply();
                }
                tileablesLen = screenData.tileables.length;
            }
            if ((CONFIG.unfitGreater || CONFIG.unfitLess) &&
"""),
]
# The same line sits in two functions, which have to agree
DIRECTION = ('            node.dir = area.width >= area.height ? "h" : "v";\n',
             "            node.dir = this.pickDir(node, area, gap, metrics);\n")
PREVIEW = [
    ("import org.kde.plasma.core as PlasmaCore;\n",
     "import org.kde.plasma.core as PlasmaCore;\nimport org.kde.kirigami as Kirigami;\n"),
    ("            color: dragPreview.frameColor\n",
     "            readonly property color accent: Kirigami.Theme.focusColor\n            color: Qt.rgba(accent.r, accent.g, accent.b, 0.3)\n"),
    ("            border.color: dragPreview.borderColor\n",
     "            border.color: Qt.rgba(accent.r, accent.g, accent.b, 0.9)\n"),
]


def replace(text, old, new, count=1):
    if text.count(old) != count:
        raise ValueError(old.strip().splitlines()[0])
    return text.replace(old, new)


def main():
    args = [a for a in sys.argv[1:] if a != "--undo"]
    root = Path(args[0]) if args else DATA / "kwin/scripts/krohnkite"
    files = [root / "contents/code/script.js", root / "contents/ui/dragpreview.qml"]
    if not all(f.is_file() for f in files):
        sys.exit(f"Krohnkite not found in {root}")
    originals = [f.with_name(f.name + ".orig") for f in files]
    texts = [f.read_text() for f in files]
    if "--undo" in sys.argv:
        for f, text, original in zip(files, texts, originals):
            if any(m in text for m in MARKS) and original.is_file():
                original.replace(f)
        print("Krohnkite is back to its original files")
        return
    if all(MARK in t for t in texts):
        print("Krohnkite already has the changes")
        return
    # An older or half-applied change: start again from the original
    texts = [o.read_text() if any(m in t for m in MARKS) and o.is_file() else t for t, o in zip(texts, originals)]
    try:
        script, preview = texts
        for old, new in SCRIPT:
            script = replace(script, old, new)
        script = replace(script, *DIRECTION, count=2)
        for old, new in PREVIEW:
            preview = replace(preview, old, new)
    except ValueError as e:
        sys.exit(f"This version of Krohnkite is different, nothing was changed (looked for: {e})")
    for f, original, before, after in zip(files, originals, texts, (script, preview)):
        original.write_text(before)
        f.write_text(f"{after.rstrip()}\n// {MARK}\n")
    print("Krohnkite improved")


main()

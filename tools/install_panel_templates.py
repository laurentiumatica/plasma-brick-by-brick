#!/usr/bin/env python3
"""Adds the theme's panels to "Add Panel" on the desktop, for this user only.

 - Brick by Brick Top Panel and Brick by Brick Dock
 - Default Panel: makes one of those two while the Brick by Brick Plasma style is in use.
   With any other style it runs KDE's own template, copied from the system.
"""
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
OUT = DATA / "plasma/layout-templates"
DEFAULT = "org.kde.plasma.desktop.defaultPanel"

specs = {s["name"]: s for s in json.loads((ROOT / "panels/panels.json").read_text())}


def panel(var, name):
    spec = dict(specs[name])
    look = (ROOT / "panels" / spec.pop("colorizer")).read_text()
    spec.pop("screen")  # the screen the menu was opened on
    return (f"var {var} = {json.dumps(spec, ensure_ascii=False)};\n"
            f"var {var}Look = {json.dumps(json.dumps(json.loads(look), separators=(',', ':'), ensure_ascii=False), ensure_ascii=False)};\n")


def write(plugin, metadata, script):
    folder = OUT / plugin / "contents"
    folder.mkdir(parents=True, exist_ok=True)
    (folder.parent / "metadata.json").write_text(json.dumps(metadata, indent=4, ensure_ascii=False) + "\n")
    (folder / "layout.js").write_text(script)


def metadata(plugin, name, description):
    return {"KPackageStructure": "Plasma/LayoutTemplate",
            "KPlugin": {"Id": plugin, "Name": name, "Description": description, "EnabledByDefault": True, "License": "GPL-3.0-or-later"},
            "X-Plasma-ContainmentCategories": ["panel"], "X-Plasma-Shell": "plasmashell"}


add = (ROOT / "tools/add_panel.js").read_text()
write("brickbybrick.toppanel", metadata("brickbybrick.toppanel", "Brick by Brick Top Panel", "Clock, buttons, meters and music bars in bricks"),
      add + panel("topPanel", "monitor-top") + "addPanel(topPanel, JSON.parse(topPanelLook));\n")
write("brickbybrick.dock", metadata("brickbybrick.dock", "Brick by Brick Dock", "Apps, desktops and music controls in bricks"),
      add + panel("dockPanel", "monitor-dock") + "addPanel(dockPanel, JSON.parse(dockPanelLook));\n")

system = [Path(d) / "plasma/layout-templates" / DEFAULT for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
stock = next((d for d in system if (d / "contents/layout.js").is_file()), None)
if stock is None:
    print("  ! KDE's default panel was not found, so only the two Brick by Brick panels were added")
else:
    write(DEFAULT, json.loads((stock / "metadata.json").read_text()), add + panel("topPanel", "monitor-top") + panel("dockPanel", "monitor-dock") + """
if (theme === "BrickByBrick") {
    addPanel(dockPanel, JSON.parse(dockPanelLook), function (panel) {
        // Where Plasma puts it; if a bottom panel is there already and the top is free, it becomes the top panel
        var used = {};
        panelIds.forEach(function (id) {
            var other = panelById(id);
            if (other && other.id !== panel.id && other.screen === panel.screen) used[other.location] = true;
        });
        return panel.location === "top" || (used.bottom && !used.top) ? [topPanel, JSON.parse(topPanelLook)] : null;
    });
} else {
    // KDE's own default panel, unchanged
""" + (stock / "contents/layout.js").read_text() + "\n}\n")

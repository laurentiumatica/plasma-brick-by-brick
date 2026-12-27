"""Create the panels described in panels/panels.json. Existing panels are not changed.

usage: apply_panels.py QDBUS_COMMAND | --print
"""
import json
import subprocess
import sys
from pathlib import Path

PANELS = Path(__file__).resolve().parent.parent / "panels"
SCRIPT = """
var spec = %s, look = %s;
if (spec.screen >= screenCount) {
    print("  ! " + spec.name + ": screen " + spec.screen + " is not connected, skipped");
} else {
    var panel = new Panel;
    panel.screen = spec.screen;
    panel.location = spec.location;
    panel.height = spec.height;
    panel.lengthMode = "fill";
    panel.hiding = "none";
    panel.floating = false;
    var ids = {};
    spec.widgets.forEach(function (w) {
        var widget = panel.addWidget(w.type);
        if (!widget) { print("  ! could not add " + w.type); return; }
        widget.currentConfigGroup = ["General"];
        for (var key in w.config) widget.writeConfig(key, w.config[key]);
        ids[w.type] = widget.id;
    });
    // Panel Colorizer refers to widgets by ID, and IDs are new on every panel
    var links = look.configurationOverrides;
    links.associations = links.associations.filter(function (a) { return a.id === -1 || a.name in ids; });
    links.associations.forEach(function (a) { if (a.id !== -1) a.id = ids[a.name]; }); // -1 is the tray's arrow
    var colorizer = panel.addWidget("luisbocanegra.panel.colorizer");
    if (!colorizer) {
        print("  ! Panel Colorizer is not installed, so " + spec.name + " has no colours or borders");
    } else {
        var separator = "org.kde.plasma.marginsseparator";
        colorizer.currentConfigGroup = ["General"];
        colorizer.writeConfig("globalSettings", JSON.stringify(look));
        if (separator in ids) {
            colorizer.writeConfig("blacklistedWidgets", JSON.stringify({widgets: [{id: ids[separator], name: separator, blacklisted: true}]}));
            colorizer.writeConfig("hiddenWidgets", JSON.stringify({widgets: [{id: ids[separator], name: separator, hide: true}]}));
        }
        colorizer.writeConfig("enableDBusService", false);
        colorizer.writeConfig("hideWidget", true);
    }
    print("  added " + spec.name);
}
"""

if len(sys.argv) != 2:
    sys.exit(__doc__)
for spec in json.loads((PANELS / "panels.json").read_text()):
    look = json.loads((PANELS / spec.pop("colorizer")).read_text())
    script = SCRIPT % tuple(json.dumps(x, separators=(",", ":")) for x in (spec, look))
    if sys.argv[1] == "--print":
        print("//PANEL\n" + script)
        continue
    result = subprocess.run([sys.argv[1], "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", script], capture_output=True, text=True)
    print((result.stdout or result.stderr).strip())

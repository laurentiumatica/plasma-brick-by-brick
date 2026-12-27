"""Create the panels described in panels/panels.json. Existing panels are not changed.

usage: apply_panels.py QDBUS_COMMAND | --print
"""
import json
import subprocess
import sys
from pathlib import Path

PANELS = Path(__file__).resolve().parent.parent / "panels"
SCRIPT = (Path(__file__).resolve().parent / "add_panel.js").read_text() + """
var spec = %s, look = %s;
if (spec.screen >= screenCount) {
    print("  ! " + spec.name + ": screen " + spec.screen + " is not connected, skipped");
} else {
    addPanel(spec, look);
    print("  added " + spec.name);
}
"""

if len(sys.argv) != 2:
    sys.exit(__doc__)
for spec in json.loads((PANELS / "panels.json").read_text()):
    look = json.loads((PANELS / spec.pop("colorizer")).read_text())
    script = SCRIPT.replace("%s", json.dumps(spec), 1).replace("%s", json.dumps(look, separators=(",", ":")), 1)
    if sys.argv[1] == "--print":
        print("//PANEL\n" + script)
        continue
    result = subprocess.run([sys.argv[1], "org.kde.plasmashell", "/PlasmaShell", "org.kde.PlasmaShell.evaluateScript", script], capture_output=True, text=True)
    print((result.stdout or result.stderr).strip())

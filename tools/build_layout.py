#!/usr/bin/env python3
"""Writes the global theme's desktop layout from panels/: a top panel and a dock on every screen."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "global-theme/OrangeBricks/contents/layouts/org.kde.plasma.desktop-layout.js"
parts = ["// Made by tools/build_layout.py\n", (ROOT / "tools/add_panel.js").read_text()]
names = {"topPanel": "monitor-top", "dockPanel": "monitor-dock"}  # the widgets fit the sizes to each screen themselves
specs = {s["name"]: s for s in json.loads((ROOT / "panels/panels.json").read_text())}
for var, name in names.items():
    spec = specs[name]
    look = json.loads((ROOT / "panels" / spec.pop("colorizer")).read_text())
    parts.append(f"var {var} = {json.dumps(spec, ensure_ascii=False)};\n")
    parts.append(f"var {var}Look = {json.dumps(json.dumps(look, separators=(',', ':'), ensure_ascii=False), ensure_ascii=False)};\n")
parts.append("""for (var screen = 0; screen < screenCount; screen++) {
    topPanel.screen = dockPanel.screen = screen;
    addPanel(topPanel, JSON.parse(topPanelLook));
    addPanel(dockPanel, JSON.parse(dockPanelLook));
}
desktopsForActivity(currentActivity()).forEach(function (desktop) {
    desktop.wallpaperPlugin = "org.kde.image";
});
""")
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("".join(parts))

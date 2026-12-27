"""Merge config/kwin.json and config/window-rules.json into the KWin settings."""
import glob
import json
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")


def write(file, group, key, value):
    subprocess.run(["kwriteconfig6", "--file", file, "--group", group, "--key", key, "--", value], check=True)


def read(file, group, key):
    out = subprocess.run(["kreadconfig6", "--file", file, "--group", group, "--key", key], check=True, capture_output=True, text=True)
    return out.stdout.strip()


def effect_installed(name):
    return any(glob.glob(f"/usr/{lib}/**/kwin/**/*{name}*", recursive=True) for lib in ("lib64/qt6", "lib/qt6", "lib/x86_64-linux-gnu/qt6"))


kwin = json.loads((ROOT / "config/kwin.json").read_text())
plugins = kwin.pop("Plugins")

# Never switch on something that is missing, or switch off KDE's blur without a replacement
if not effect_installed("better_blur_dx"):
    print("  ! Better Blur DX not found, keeping KDE's own blur")
    plugins.pop("better_blur_dxEnabled")
    plugins.pop("blurEnabled")
if not effect_installed("shapecorners"):
    print("  ! KDE Rounded Corners not found, windows will have no coloured border")
    plugins.pop("kwin4_effect_shapecornersEnabled")
krohnkite = (DATA / "kwin/scripts/krohnkite").is_dir() or Path("/usr/share/kwin/scripts/krohnkite").is_dir()
if not krohnkite:
    print("  ! Krohnkite not found, windows will not tile automatically")
    plugins.pop("krohnkiteEnabled")

for group, settings in {**kwin, "Plugins": plugins}.items():
    for key, value in settings.items():
        write("kwinrc", group, key, value)

rules = json.loads((ROOT / "config/window-rules.json").read_text())
if not krohnkite:
    rules = [r for r in rules if "maximizehoriz" not in r["settings"]]
for rule in rules:
    for key, value in rule["settings"].items():
        write("kwinrulesrc", rule["id"], key, value)
ours = [r["id"] for r in rules]
existing = [r for r in read("kwinrulesrc", "General", "Order").split(",") if r and r not in ours]
# The first matching rule wins, so the video bridge rule has to come before the opacity rule
write("kwinrulesrc", "General", "Order", ",".join(ours[:1] + existing + ours[1:]))

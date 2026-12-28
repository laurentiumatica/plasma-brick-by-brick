"""Switch between Better Blur DX and KDE's own blur.

Usage: better_blur.py on|off [--no-backup]
"""
import glob
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
BETTER, STOCK = "better_blur_dx", "blur"


def write(group, key, value):
    subprocess.run(["kwriteconfig6", "--file", "kwinrc", "--group", group, "--key", key, "--", value], check=True)


def kwin(path, method, *args):
    """What KWin answers, or an empty string if it can't be reached."""
    for command in ("qdbus-qt6", "qdbus6"):
        if shutil.which(command):
            result = subprocess.run([command, "org.kde.KWin", path, method, *args], capture_output=True, text=True)
            return result.stdout.strip() if result.returncode == 0 else ""
    return ""


def installed():
    return any(glob.glob(f"/usr/{lib}/**/kwin/**/*{BETTER}*", recursive=True) for lib in ("lib64/qt6", "lib/qt6", "lib/x86_64-linux-gnu/qt6"))


def backup():
    if (CONFIG / "kwinrc").is_file():
        folder = CONFIG / time.strftime("brick-by-brick-backup-%Y%m%d-%H%M%S")
        folder.mkdir(parents=True, exist_ok=True)
        shutil.copy2(CONFIG / "kwinrc", folder)
        print(f"Backup of your current settings: {folder}")


def main():
    args = [a for a in sys.argv[1:] if a != "--no-backup"]
    if args not in (["on"], ["off"]):
        sys.exit(__doc__.strip())
    on = args == ["on"]
    if on and not installed():
        sys.exit("  ! Better Blur DX is not installed, so KDE's own blur stays; see README")
    if "--no-backup" not in sys.argv:
        backup()
    if on:
        for group, settings in json.loads((ROOT / "config/better-blur.json").read_text()).items():
            for key, value in settings.items():
                write(group, key, value)
    write("Plugins", f"{BETTER}Enabled", "true" if on else "false")
    write("Plugins", f"{STOCK}Enabled", "false" if on else "true")
    new, old = (BETTER, STOCK) if on else (STOCK, BETTER)
    kwin("/KWin", "org.kde.KWin.reconfigure")
    kwin("/Effects", "org.kde.kwin.Effects.unloadEffect", old)
    kwin("/Effects", "org.kde.kwin.Effects.loadEffect", new)
    if kwin("/Effects", "org.kde.kwin.Effects.isEffectLoaded", new) != "true":
        print("  ! KWin did not switch right away; log out and back in")
    print("Better Blur is on. To go back: python3 tools/better_blur.py off" if on else "Better Blur is off, KDE's own blur is on")


if __name__ == "__main__":
    main()

"""Switch automatic tiling on or off. Without it, KDE manages the windows as usual.

Usage: tiling.py on|off [--no-backup]
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

try:
    import dbus
except ImportError:
    sys.exit("  ! python3-dbus is needed to switch the tiling")

ROOT = Path(__file__).resolve().parent.parent
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
TILING = json.loads((ROOT / "config/tiling.json").read_text())
RULE = TILING["rule"]
SHORTCUTS = json.loads((ROOT / "config/shortcuts.json").read_text())


def write(file, group, key, *value):
    subprocess.run(["kwriteconfig6", "--file", file, "--group", group, "--key", key, *(["--", *value] if value else ["--delete"])], check=True)


def read(file, group, key):
    out = subprocess.run(["kreadconfig6", "--file", file, "--group", group, "--key", key], check=True, capture_output=True, text=True)
    return out.stdout.strip()


def installed(kind, name):
    return any((folder / "kwin" / kind / name).is_dir() for folder in (DATA, Path("/usr/share")))


def backup():
    folder = CONFIG / time.strftime("brick-by-brick-backup-%Y%m%d-%H%M%S")
    folder.mkdir(parents=True, exist_ok=True)
    for name in ("kwinrc", "kwinrulesrc", "kglobalshortcutsrc"):
        if (CONFIG / name).is_file():
            shutil.copy2(CONFIG / name, folder)
    print(f"Backup of your current settings: {folder}")


def set_plugins(on):
    for name in TILING["plugins"]:
        write("kwinrc", "Plugins", f"{name}Enabled", "true" if on else "false")


def set_rule(on):
    order = [r for r in read("kwinrulesrc", "General", "Order").split(",") if r and r != RULE["id"]]
    for key, value in RULE["settings"].items():
        write("kwinrulesrc", RULE["id"], key, *([value] if on else []))
    write("kwinrulesrc", "General", "Order", ",".join(order + [RULE["id"]] * on))


class Shortcuts:
    """The tiling shortcuts, without taking keys from other apps."""

    def __init__(self, bus):
        self.accel = dbus.Interface(bus.get_object("org.kde.kglobalaccel", "/kglobalaccel"), "org.kde.KGlobalAccel")
        actions = [a for c in self.accel.allMainComponents() for a in self.accel.allActionsForComponent(c)]
        self.ours = {str(a[1]): a for a in actions if a[0] == "kwin" and str(a[1]) in SHORTCUTS}
        self.others = [a for a in actions if not (a[0] == "kwin" and str(a[1]) in SHORTCUTS)]

    def assign(self, name, codes):
        keys = [dbus.Struct((dbus.Array([c, 0, 0, 0], signature="i"),), signature="ai") for c in codes]
        self.accel.setForeignShortcutKeys(self.ours[name], dbus.Array(keys, signature="(ai)"))

    def assign_free(self, name, codes, taken):
        for code in codes:
            if code in taken:
                print(f'  ! a key of "{name}" is used by "{taken[code]}", skipped')
        self.assign(name, [c for c in codes if c not in taken])

    def switch(self, on):
        taken = {int(s[0][0]): str(a[3]) for a in self.others for s in self.accel.shortcutKeys(a) if int(s[0][0])}
        krohnkite = [n for n in self.ours if n.startswith("Krohnkite")]
        kde = [n for n in self.ours if n not in krohnkite] # quick tiling, which has Meta+arrows when Krohnkite is off
        if on:
            for name in kde + krohnkite:
                self.assign_free(name, [s["code"] for s in SHORTCUTS[name]], taken)
            return
        for name in krohnkite:
            self.assign(name, [])
        for name in kde:
            if not any(int(s[0][0]) for s in self.accel.shortcutKeys(self.ours[name])): # else it has keys the user chose
                self.assign_free(name, [int(s[0][0]) for s in self.accel.defaultShortcutKeys(self.ours[name])], taken)


def effects(bus):
    return dbus.Interface(bus.get_object("org.kde.KWin", "/Effects"), "org.kde.kwin.Effects")


def scripting(bus):
    return dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting"), "org.kde.kwin.Scripting")


def update_gaps(on):
    """The gap script runs without tiling too, but then it only keeps the gaps."""
    folder = str(ROOT / "kwin-scripts/evengaps")
    for action in ("-u", "-i"):
        if subprocess.run(["kpackagetool6", "-t", "KWin/Script", action, folder], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
            break
    else:
        print("  ! the gap script could not be installed")
    write("kwinrc", "Script-evengaps", "Tiling", "true" if on else "false")
    write("kwinrc", "Plugins", "evengapsEnabled", "true")


def release_windows(scripts, bus):
    """Krohnkite keeps its tiles below other windows, and leaves them there when it stops."""
    code = 'workspace.stackingOrder.forEach(w => { if (w.normalWindow && w.keepBelow && w.resourceClass !== "xwaylandvideobridge") w.keepBelow = false; });'
    with tempfile.NamedTemporaryFile("w", suffix=".js") as file:
        file.write(code)
        file.flush()
        number = int(scripts.loadScript(file.name, "brick-by-brick-release", signature="ss"))
        dbus.Interface(bus.get_object("org.kde.KWin", f"/Scripting/Script{number}"), "org.kde.kwin.Script").run()
        time.sleep(0.5)
        scripts.unloadScript("brick-by-brick-release")


def main():
    args = [a for a in sys.argv[1:] if a != "--no-backup"]
    if args not in (["on"], ["off"]):
        sys.exit(__doc__.strip())
    on = args == ["on"]
    if on and not installed("scripts", "krohnkite"):
        sys.exit("  ! Krohnkite is not installed; see README")
    if "--no-backup" not in sys.argv:
        backup()
    bus = dbus.SessionBus()
    kwin = dbus.Interface(bus.get_object("org.kde.KWin", "/KWin"), "org.kde.KWin")
    if on:
        if not installed("effects", "bricktiles"):
            subprocess.run(["kpackagetool6", "-t", "KWin/Effect", "-i", str(ROOT / "kwin-effects/bricktiles")], check=True, stdout=subprocess.DEVNULL)
        if (DATA / "kwin/scripts/krohnkite").is_dir() and subprocess.run([sys.executable, str(ROOT / "tools/patch_krohnkite.py")]).returncode:
            print("  ! Krohnkite was left as it is")
        for group, settings in TILING["kwinrc"].items():
            for key, value in settings.items():
                write("kwinrc", group, key, value)
        set_plugins(True)
        update_gaps(True)
        set_rule(True)
        scripts = scripting(bus)
        scripts.unloadScript("evengaps") # it reads its settings when it starts
        kwin.reconfigure()
        for second in range(40): # KWin can take about 20 seconds to notice a script that was just installed
            time.sleep(1)
            scripts.start()
            if all(scripts.isScriptLoaded(name) for name in ("krohnkite", "evengaps")):
                break
            if second == 3:
                print("Waiting for KWin to find Krohnkite, up to 40 seconds")
        shortcuts = Shortcuts(bus)
        if any(n.startswith("Krohnkite") for n in shortcuts.ours): # they exist once it runs
            shortcuts.switch(True)
        else:
            sys.exit("  ! Krohnkite is not running yet; log in again and run this once more")
        effects(bus).loadEffect("bricktiles")
        print("Automatic tiling is on. To go back: python3 tools/tiling.py off")
    else:
        Shortcuts(bus).switch(False)
        set_plugins(False)
        update_gaps(False)
        set_rule(False)
        kwin.reconfigure()
        effects(bus).unloadEffect("bricktiles")
        scripts = scripting(bus)
        for name in ("krohnkite", "evengaps"):
            scripts.unloadScript(name)
        for _ in range(2): # Krohnkite can still be busy with a last change
            time.sleep(1)
            release_windows(scripts, bus)
        scripts.start() # the gap script, now for the gaps only
        print("Automatic tiling is off, KDE manages the windows")


if __name__ == "__main__":
    try:
        main()
    except dbus.DBusException as error:
        sys.exit(f"  ! {error.get_dbus_message()}")

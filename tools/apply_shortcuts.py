"""Set the tiling shortcuts from config/shortcuts.json, without taking keys from other apps."""
import json
import sys
from pathlib import Path

try:
    import dbus
except ImportError:
    sys.exit("  ! python3-dbus is needed to set shortcuts")

wanted = json.loads((Path(__file__).resolve().parent.parent / "config/shortcuts.json").read_text())
try:
    bus = dbus.SessionBus()
    accel = dbus.Interface(bus.get_object("org.kde.kglobalaccel", "/kglobalaccel"), "org.kde.KGlobalAccel")
    actions = [a for c in accel.allMainComponents() for a in accel.allActionsForComponent(c)]
except dbus.DBusException as error:
    sys.exit(f"  ! {error.get_dbus_message()}")

ours = {str(a[1]): a for a in actions if a[0] == "kwin" and str(a[1]) in wanted}
if not any(name.startswith("Krohnkite") for name in ours):
    sys.exit("  ! Krohnkite is not running yet; log in again and run tools/apply_shortcuts.py")
taken = {int(s[0][0]): str(a[3]) for a in actions if not (a[0] == "kwin" and str(a[1]) in wanted) for s in accel.shortcutKeys(a) if int(s[0][0])}


def assign(name, codes):
    keys = [dbus.Struct((dbus.Array([c, 0, 0, 0], signature="i"),), signature="ai") for c in codes]
    accel.setForeignShortcutKeys(ours[name], dbus.Array(keys, signature="(ai)"))


# KDE's quick tiling gives up Meta+arrows first
for name in sorted(ours, key=lambda n: n.startswith("Krohnkite")):
    codes = []
    for shortcut in wanted[name]:
        if shortcut["code"] in taken:
            print(f"  ! {shortcut['keys']} is used by \"{taken[shortcut['code']]}\", skipped for {name}")
        else:
            codes.append(shortcut["code"])
    assign(name, codes)

"""Switch the music bars in the top panel on or off.

Usage: music_bars.py on|off|update [--no-backup]     (update: only refresh the files, if they are installed)
"""
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
PANELS = CONFIG / "plasma-org.kde.plasma.desktop-appletsrc"
WIDGET, SPACER = "local.visualbricks", "org.kde.plasma.panelspacer"
SERVICE = "brick-by-brick-visualiser.service"
HELPER, UNIT = DATA / "brick-by-brick/visualiser.py", CONFIG / "systemd/user" / SERVICE


def quiet(*command):
    try:
        return subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0
    except FileNotFoundError:
        return False


def systemd(*args):
    return quiet("systemctl", "--user", *args)


def installed():
    return (DATA / "plasma/plasmoids" / WIDGET).is_dir()


def install_files():
    folder = str(ROOT / "plasmoids" / WIDGET)
    if not quiet("kpackagetool6", "-t", "Plasma/Applet", "-u", folder) and not quiet("kpackagetool6", "-t", "Plasma/Applet", "-i", folder):
        sys.exit("  ! could not install the music bars widget")
    for source, target in ((ROOT / "session/visualiser.py", HELPER), (ROOT / "session" / SERVICE, UNIT)):
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
    systemd("daemon-reload")


def swapped(text, old, new):
    """The panel settings with one widget replaced by the other in the theme's top panels, and how many were replaced."""
    sections = re.split(r"(?m)^(?=\[)", text)
    head = re.compile(r"\[Containments\]\[(\d+)\]\[Applets\]\[\d+\]\n")
    kinds = {}
    for section in sections:
        if match := head.match(section):
            plugin = re.search(r"(?m)^plugin=(.*)$", section)
            kinds.setdefault(match[1], []).append(plugin[1] if plugin else "")
    ours = {panel for panel, plugins in kinds.items() if "local.brickclock" in plugins and "local.panelbricks" in plugins}
    count, done = 0, set()
    for i, section in enumerate(sections):
        match = head.match(section)
        if match and match[1] in ours - done and f"\nplugin={old}\n" in section and (new == SPACER or new not in kinds[match[1]]):
            sections[i] = section.replace(f"\nplugin={old}\n", f"\nplugin={new}\n")
            count += 1
            if new == WIDGET:
                done.add(match[1])  # one set of bars per panel
    return "".join(sections), count


def change_panels(old, new):
    """Plasma writes this file when it closes, so it has to be closed while the file changes."""
    if not PANELS.is_file() or not swapped(PANELS.read_text(), old, new)[1]:
        return 0
    managed = systemd("is-active", "plasma-plasmashell.service")
    print("Restarting the panels")
    if managed:
        systemd("stop", "plasma-plasmashell.service")
    else:
        quiet("kquitapp6", "plasmashell")
    for _ in range(20):
        if not quiet("pgrep", "-u", str(os.getuid()), "-x", "plasmashell"):
            break
        time.sleep(0.5)
    try:
        text, count = swapped(PANELS.read_text(), old, new)
        fresh = PANELS.with_name(PANELS.name + ".new")
        fresh.write_text(text)
        shutil.copymode(PANELS, fresh)
        fresh.replace(PANELS)
    finally:
        if managed:
            systemd("start", "plasma-plasmashell.service")
        else:
            subprocess.Popen(["plasmashell"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return count


def backup():
    folder = CONFIG / time.strftime("brick-by-brick-backup-%Y%m%d-%H%M%S")
    folder.mkdir(parents=True, exist_ok=True)
    if PANELS.is_file():
        shutil.copy2(PANELS, folder)
    print(f"Backup of your current panels: {folder}")


def main():
    args = [a for a in sys.argv[1:] if a != "--no-backup"]
    if args not in (["on"], ["off"], ["update"]):
        sys.exit(__doc__.strip())
    if args == ["update"]:
        if installed():
            known = UNIT.exists()  # missing after a move from the old name, Orange Bricks
            install_files()
            systemd("try-restart", SERVICE) if known else systemd("enable", "--now", SERVICE)
        return
    if "--no-backup" not in sys.argv:
        backup()
    if args == ["on"]:
        install_files()
        if not (quiet("gst-inspect-1.0", "spectrum") and quiet("gst-inspect-1.0", "pipewiresrc")
                and quiet("python3", "-c", 'import gi; gi.require_version("Gst", "1.0")')):
            print("  ! GStreamer parts are missing, so the music bars will not move; see README")
        if not (systemd("enable", SERVICE) and systemd("restart", SERVICE)):
            print("  ! could not start the music helper")
        change_panels(SPACER, WIDGET)
        if PANELS.is_file() and f"\nplugin={WIDGET}\n" in PANELS.read_text():
            print("The music bars are on. To go back: python3 tools/music_bars.py off")
        else:
            print("The music bars are installed. There is no Brick by Brick top panel yet: add one, then run this again,\n"
                  "or add the Visual Bricks widget to a panel yourself")
    else:
        change_panels(WIDGET, SPACER)
        systemd("disable", "--now", SERVICE)
        HELPER.unlink(missing_ok=True)
        UNIT.unlink(missing_ok=True)
        systemd("daemon-reload")
        if installed():
            quiet("kpackagetool6", "-t", "Plasma/Applet", "-r", WIDGET)
        print("The music bars are off")


if __name__ == "__main__":
    main()

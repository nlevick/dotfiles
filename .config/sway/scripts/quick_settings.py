#!/usr/bin/python3 -B
"""Small, keyboard- and mouse-operated Fuzzel settings menu."""
import json
from pathlib import Path
import subprocess as sp

from desktop import SCREENS, choose, order, sway

ICONS = Path.home() / ".config/fuzzel/icons"
UNIT = "waybar-keep-awake.service"


def read(*args):
    return sp.check_output(args, text=True, timeout=3, stderr=sp.PIPE).strip()


def run(*args):
    sp.run(args, check=True, text=True, stderr=sp.PIPE, timeout=20)


def active(unit, user=False):
    return sp.run(["systemctl", *(["--user"] if user else []), "is-active", "--quiet", unit],
                  timeout=3).returncode == 0


def audio(kind):
    devices = json.loads(read("pactl", "-f", "json", "list", kind + "s"))
    current = read("pactl", "get-default-" + kind)
    return [d for d in devices if not d["name"].endswith(".monitor")], current


def short_name(device):
    for key, label in [("SC6x5", "Headset"), ("GeneralPlus", "Speakers"),
                       ("hdmi", "HDMI"), ("pci-", "Laptop")]:
        if key in device["name"]:
            return "USB mic" if label == "Speakers" and device["name"].startswith("alsa_input") else label
    return device["description"]


def select_audio(kind, items, current):
    rows = [("● " if d["name"] == current else "  ") + short_name(d) for d in items]
    target = items[choose("Output" if kind == "sink" else "Input", rows)]["name"]
    run("pactl", "set-default-" + kind, target)
    if kind == "sink":
        for stream in read("pactl", "list", "short", "sink-inputs").splitlines():
            index = stream.split()[0]
            if index != "0":
                sp.run(["pactl", "move-sink-input", index, target])


def displays():
    screens = sorted([o for o in sway("get_outputs") if o["active"]], key=order)
    labels = [f"{SCREENS.get(o['name'], o['name']):<8} {o['name']}   {o['rect']['width']}×{o['rect']['height']}"
              for o in screens]
    screen = screens[choose("Display", labels)]
    modes = screen["modes"]
    choices = ["Focus this display"] + [
        ("● " if m == screen["current_mode"] else "  ") +
        f"{m['width']}×{m['height']}   {m['refresh']/1000:g} Hz" for m in modes]
    idx = choose("Display", choices)
    if idx == 0:
        run("swaymsg", "focus", "output", screen["name"])
    else:
        m = modes[idx - 1]
        run("swaymsg", "output", screen["name"], "mode",
            f"{m['width']}x{m['height']}@{m['refresh']/1000:g}Hz")


def bluetooth(enabled):
    if not enabled:
        choose("Bluetooth", ["Start Bluetooth service"])
        run("systemctl", "start", "bluetooth.service")
    powered = "Powered: yes" in read("bluetoothctl", "show")
    if not powered:
        choose("Bluetooth", ["Turn Bluetooth on"])
        run("bluetoothctl", "power", "on")
        return
    devices = read("bluetoothctl", "devices", "Paired").splitlines()
    connected = read("bluetoothctl", "devices", "Connected")
    actions = [("disconnect" if d.split()[1] in connected else "connect", d.split()[1],
                d.split(maxsplit=2)[-1]) for d in devices]
    idx = choose("Bluetooth", [f"{a.title()} {name}" for a, _, name in actions] +
                 ["Manage devices in bluetoothctl", "Turn Bluetooth off"])
    if idx < len(actions):
        run("bluetoothctl", *actions[idx][:2])
    elif idx == len(actions):
        sp.Popen(["foot", "bluetoothctl"])
    else:
        run("bluetoothctl", "power", "off")


def brightness():
    levels = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100]
    level = levels[choose("Laptop brightness", [f"{v}%" for v in levels])]
    run("brightnessctl", "-c", "backlight", "set", f"{level}%")


def awake_toggle(enabled):
    if enabled:
        run("systemctl", "--user", "stop", UNIT)
    else:
        run("systemd-run", "--user", "--collect", "--unit=" + UNIT,
            "systemd-inhibit", "--what=idle", "--why=Waybar keep awake", "sleep", "infinity")


def main():
    rows, actions = [], []

    def add(label, icon, status, action):
        rows.append(f"{label:<17} {status:>12}\0icon\x1f{ICONS}/{icon}.svg")
        actions.append(action)

    for kind, label, icon in [("sink", "Audio output", "audio-volume-high"), ("source", "Audio input", "audio-input-microphone")]:
        items, current = audio(kind)
        if items:
            status = next((short_name(d) for d in items if d["name"] == current), "Select")
            add(label, icon, status, lambda k=kind, i=items, c=current: select_audio(k, i, c))
    add("Network", "network-wired", read("nmcli", "-t", "-f", "STATE", "general").capitalize(),
        lambda: sp.Popen(["foot", "-T", "waybar_nmtui", "nmtui"]))
    bt = active("bluetooth.service")
    add("Bluetooth", "bluetooth-active", "Manage" if bt else "Off", lambda: bluetooth(bt))
    add("Displays", "video-display", "Focus / mode", displays)
    pct = read("brightnessctl", "-c", "backlight", "-m").split(",")[3]
    add("Laptop brightness", "display-brightness", pct, brightness)
    dnd = "do-not-disturb" in read("makoctl", "mode").splitlines()
    add("Do not disturb", "notifications-disabled", "On" if dnd else "Off", lambda: run("makoctl", "mode", "-t", "do-not-disturb"))
    awake = active(UNIT, user=True)
    add("Keep awake", "coffee", "On" if awake else "Off", lambda: awake_toggle(awake))
    actions[choose("Settings", rows)]()


if __name__ == "__main__":
    try:
        main()
    except (sp.SubprocessError, OSError, RuntimeError) as error:
        sp.run(["notify-send", "Quick settings", str(getattr(error, "stderr", None) or error)[:200]])

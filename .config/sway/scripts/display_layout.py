"""Arrange active displays in Waybar order on startup, hotplug, and lid changes."""
import json
from pathlib import Path
import subprocess

from desktop import order, sway

PANEL = "eDP-1"


def commands(outputs, closed):
    active = [o for o in outputs if o["active"]]
    panel = next((o for o in outputs if o["name"] == PANEL), None)
    external = any(o["name"] != PANEL and o.get("power", True) for o in active)
    show_panel = not closed or not external
    if panel and panel["active"] != show_panel:
        # The resulting output event supplies the new logical display widths.
        return ["output " + PANEL + (" disable" if panel["active"] else " enable")]

    changes = []
    x = 0
    for output in sorted(active, key=order):
        rect = output["rect"]
        if (rect["x"], rect["y"]) != (x, 0):
            changes.append(f'output {output["name"]} pos {x} 0')
        x += rect["width"]
    return changes


def lid_closed():
    for path in Path("/proc/acpi/button/lid").glob("*/state"):
        if "closed" in path.read_text():
            return True
    return False


if __name__ == "__main__":
    # Sway sends an initial tick immediately after subscribing.
    with subprocess.Popen(["swaymsg", "-mrt", "subscribe", '["output","tick"]'],
                          stdout=subprocess.PIPE, text=True) as events:
        for line in events.stdout:
            event = json.loads(line)
            if "payload" in event and not event["first"] and event["payload"] != "lid":
                continue
            changes = commands(sway("get_outputs"), lid_closed())
            if changes:
                subprocess.run(["swaymsg", "; ".join(changes)])

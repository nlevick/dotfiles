"""Number visible workspaces and place the first app windows at Sway login."""
import os
import time

import i3ipc

from desktop import order, sway
from display_layout import commands, lid_closed

LEFT, RIGHT = "DP-4", "DP-3"
APPS = {"librewolf": "librewolf", "freetube": "/usr/bin/freetube"}


def initial_outputs():
    # Let the layout listener finish lid handling and display positioning.
    previous = []
    for _ in range(30):
        time.sleep(0.1)
        outputs = sway("get_outputs")
        active = sorted((o for o in outputs if o["active"]), key=order)
        current = [(o["name"], o["current_workspace"]) for o in active]
        if current and current == previous and not commands(outputs, lid_closed()):
            break
        previous = current
    return active


def initialize(ipc, outputs):
    names = [o["name"] for o in outputs]
    # Rename in two passes so swaps never collide with existing numbers.
    renames = [(o["current_workspace"], n) for n, o in enumerate(outputs, 1)
               if o["current_workspace"] != str(n)]
    for old, n in renames:
        ipc.command(f'rename workspace "{old}" to login-{n}')
    for _, n in renames:
        ipc.command(f'rename workspace login-{n} to "{n}"')

    primary = LEFT if LEFT in names else names[0]
    secondary = RIGHT if RIGHT in names else names[-1]
    if secondary == primary:
        secondary = next((name for name in names if name != primary), None)
    ipc.command(f"focus output {primary}")
    return {"librewolf": names.index(primary) + 1,
            "freetube": names.index(secondary) + 1 if secondary else 2}


def launch(ipc, targets):
    primary_workspace = targets["librewolf"]

    # Subscribe before launching so even fast windows are placed exactly once.
    def start(conn, event):
        if event.first:
            for command in APPS.values():
                conn.command(f"exec {command}")

    def place(conn, event):
        window = event.container
        key = (window.app_id or window.window_class or "").lower()
        if key not in targets:
            return
        target = targets.pop(key)
        conn.command(f"[con_id={window.id}] move container to workspace number {target}")
        if not targets:
            conn.command(f"workspace number {primary_workspace}")
            conn.main_quit()

    ipc.on("tick", start)
    ipc.on("window::new", place)
    ipc.main(timeout=30)


if __name__ == "__main__":
    connection = i3ipc.Connection(socket_path=os.environ["SWAYSOCK"])
    screens = initial_outputs()
    if screens:
        launch(connection, initialize(connection, screens))

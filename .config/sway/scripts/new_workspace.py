"""Open the lowest unused numbered workspace on the focused output."""
import subprocess

from desktop import sway


if __name__ == "__main__":
    used = {ws["num"] for ws in sway("get_workspaces")}
    number = 1
    while number in used:
        number += 1
    subprocess.run(["swaymsg", "workspace", "number", str(number)], check=True)

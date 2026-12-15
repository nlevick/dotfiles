"""Cycle existing numbered workspaces across outputs in numeric order."""
import subprocess
import sys

from desktop import sway


def adjacent(workspaces, step):
    numbers = sorted({w["num"] for w in workspaces if w["num"] >= 0})
    current = next((w["num"] for w in workspaces if w["focused"]), None)
    if not numbers or current is None:
        return None
    if current < 0:
        return numbers[0 if step > 0 else -1]
    if len(numbers) > 1:
        return numbers[(numbers.index(current) + step) % len(numbers)]


if __name__ == "__main__":
    target = adjacent(sway("get_workspaces"), int(sys.argv[1]))
    if target is not None:
        subprocess.run(["swaymsg", "workspace", "number", str(target)], check=True)

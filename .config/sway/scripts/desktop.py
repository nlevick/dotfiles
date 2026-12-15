"""Shared display order and Fuzzel selection for Sway."""
import json
from pathlib import Path
import subprocess


SCREENS = {"eDP-1": "Laptop", "DP-4": "Left", "DP-3": "Right"}


def order(output):
    name = output["name"]
    return list(SCREENS).index(name) if name in SCREENS else len(SCREENS)


def sway(query):
    return json.loads(subprocess.check_output(["swaymsg", "-r", "-t", query]))


def choose(prompt, rows, *, windows=False):
    if not rows:
        raise RuntimeError("No options available")
    args = ["fuzzel", "--dmenu", "--only-match", "--index", "-p", prompt + "  ",
            "-l", str(min(len(rows), 12))]
    if windows:
        args += ["-w", "84"]
    else:
        args += ["--config", str(Path.home() / ".config/fuzzel/waybar.ini")]
    result = subprocess.run(args, input="".join(" ".join(row.splitlines()) + "\n" for row in rows),
                            text=True, stdout=subprocess.PIPE)
    if result.returncode or not result.stdout.strip().isdigit():
        raise SystemExit
    return int(result.stdout)


def windows(node):
    if node.get("app_id") or node.get("window") or node.get("shell"):
        yield node
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from windows(child)


def window_rows(tree):
    for output in sorted(tree["nodes"], key=order):
        if output["name"] == "__i3":
            continue
        label = SCREENS.get(output["name"], output["name"])
        for ws in sorted(output["nodes"], key=lambda n: n.get("num", -1)):
            if ws["type"] != "workspace":
                continue
            for win in windows(ws):
                app = win.get("app_id") or (win.get("window_properties") or {}).get("class") or "X11"
                mark = "●" if win.get("focused") else " "
                row = f"{mark} {label:<7} {ws['name']:>2}   {app:<18.18}  {win.get('name') or ''}"
                yield row, win["id"]


if __name__ == "__main__":
    items = list(window_rows(sway("get_tree")))
    if items:
        index = choose("Windows", [row for row, _ in items], windows=True)
        subprocess.run(["swaymsg", f"[con_id={items[index][1]}] focus"], check=True)

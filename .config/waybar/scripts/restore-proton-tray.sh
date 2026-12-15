#!/bin/bash
# Proton registers once. A replacement tray watcher can lose the existing icon.
# Waybar runs this once per display, so only one copy needs to handle it.
exec 9>"$XDG_RUNTIME_DIR/waybar-proton-tray.lock"
flock -n 9 || exit 0
watcher=org.kde.StatusNotifierWatcher
for delay in 0.2 0.5 1 2; do
    sleep "$delay"
    items=$(busctl --user get-property "$watcher" /StatusNotifierWatcher "$watcher" RegisteredStatusNotifierItems 2>/dev/null) || continue
    service=$(busctl --user --no-legend list | awk '$1 ~ /^org\.kde\.StatusNotifierItem-proton\.vpn\.app\.gtk-[0-9]+$/ {print $1; exit}')
    [[ -n "$service" && "$items" != *"$service/"* ]] || exit 0
    busctl --user call "$watcher" /StatusNotifierWatcher "$watcher" RegisterStatusNotifierItem s "$service" && exit 0
done

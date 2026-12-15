#!/bin/bash
# Only an explicit selection can run an action. Escape cancels.
actions=("Lock" "Suspend" "Hibernate" "Log out" "Reboot" "Reboot to UEFI" "Shutdown")
icons=(lock-screen suspend hibernate log-out reboot reboot-update shutdown)
selection=$(
    for i in "${!actions[@]}"; do
        printf '%s\0icon\x1f%s/.config/fuzzel/icons/system-%s.svg\n' "${actions[i]}" "$HOME" "${icons[i]}"
    done | fuzzel --config "$HOME/.config/fuzzel/waybar.ini" --dmenu --only-match -l 7 -p 'Power  '
) || exit 0
case "$selection" in
    "${actions[0]}") gtklock ;;
    "${actions[1]}") systemctl suspend-then-hibernate ;;
    "${actions[2]}") systemctl hibernate ;;
    "${actions[3]}") swaymsg exit ;;
    "${actions[4]}") systemctl reboot ;;
    "${actions[5]}") systemctl reboot --firmware-setup ;;
    "${actions[6]}") systemctl poweroff ;;
esac

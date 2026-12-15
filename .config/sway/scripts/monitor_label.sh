#!/bin/bash
# Only output changes affect visibility. Keep the same icon when focus moves.
render() {
    swaymsg -r -t get_outputs | jq -cr --arg name "$1" --arg label "$2" '
        map(select(.active and .name == $name))[0] as $output |
        if $output then {text:" ", tooltip:($label + " · " + $name), class:(if $output.focused then "focused" else "inactive" end)}
        else {text:""} end'
}
coproc EVENTS { exec swaymsg -m -r -t subscribe '["output","workspace"]'; }
listener=$EVENTS_PID
trap 'kill "$listener" 2>/dev/null || true' EXIT
trap 'exit 0' TERM INT HUP
render "$@"
while read -r event <&"${EVENTS[0]}"; do
    case "$event" in
        *'"focus"'*|*'"unspecified"'*|*'"move"'*) render "$@" ;;
    esac
done

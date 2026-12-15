#!/bin/bash

# Keep the cycle order independent of USB connection order and PipeWire IDs.
outputs=(
  alsa_output.pci-0000_00_1f.3.analog-stereo
  alsa_output.usb-GeneralPlus_USB_Audio_Device-00.analog-stereo
  alsa_output.usb-Sennheiser_Sennheiser_SC6x5_USB_A002120201903133-00.analog-stereo
)

current=$(pactl get-default-sink) || exit 1
declare -A connected
while read -r id name _; do
  connected["$name"]=$id
done < <(pactl list short sinks)

# Start at the first output if the default is outside the cycle.
start=0
for i in "${!outputs[@]}"; do
  if [[ ${outputs[i]} == "$current" ]]; then
    start=$((i + 1))
    break
  fi
done

count=${#outputs[@]}
for ((i = 0; i < count; i++)); do
  next=${outputs[(start + i) % count]}
  [[ -n ${connected[$next]} ]] || continue
  [[ $next != "$current" ]] || exit 0

  # Change the default even when nothing is playing.
  pactl set-default-sink "$next" || exit 1
  while read -r stream sink _; do
    [[ $stream == 0 || $sink == "${connected[$next]}" ]] && continue
    pactl move-sink-input "$stream" "$next"
  done < <(pactl list short sink-inputs)
  exit 0
done

echo "No configured audio output is connected." >&2
exit 1

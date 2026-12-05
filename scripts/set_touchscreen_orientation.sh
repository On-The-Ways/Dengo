#!/bin/bash
# X11 desktop only. Does not access robot devices or publish control commands.
# Both absolute input interfaces belong to the inverted wch.cn panel.
set -euo pipefail
rotation=${1:-inverted}
case "$rotation" in
  inverted) matrix=(-1 0 1 0 -1 1 0 0 1) ;;
  normal) matrix=(1 0 0 0 1 0 0 0 1) ;;
  *) echo "Usage: $0 [inverted|normal]" >&2; exit 2 ;;
esac
if [[ ${XDG_SESSION_TYPE:-x11} != x11 || -z ${DISPLAY:-} ]]; then
  echo "Run inside the logged-in X11 desktop session." >&2
  exit 1
fi
layout=$(xrandr --query)
if [[ $(awk '$2 == "connected" {n++} END {print n+0}' <<<"$layout") != 1 ]] ||
   ! awk '$1 == "DP-1" && $2 == "connected" {found=1} END {exit !found}' <<<"$layout"; then
  echo "Expected the single DP-1 display; review mapping after display changes." >&2
  exit 1
fi
touch_ids=()
while read -r device; do
  properties=$(xinput list-props "$device")
  if grep -Eq 'Device Product ID.*10176, 2137' <<<"$properties"; then
    touch_ids+=("$device")
  fi
done < <(xinput list --short | sed -nE '/wch\.cn TouchScreen/s/.*id=([0-9]+).*/\1/p')
if (( ${#touch_ids[@]} == 0 )); then
  echo "wch.cn touchscreen absent; display and input left unchanged." >&2
  exit 1
fi
xrandr --output DP-1 --rotate "$rotation"
for device in "${touch_ids[@]}"; do
  xinput set-prop "$device" 'Coordinate Transformation Matrix' "${matrix[@]}"
done
echo "DP-1: $rotation; physical touch interfaces: ${touch_ids[*]}"

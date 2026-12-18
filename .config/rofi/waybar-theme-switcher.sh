#!/usr/bin/env bash

# Choose between every visible Waybar profile below ~/.config. A profile is a
# directory named waybar* that contains config.jsonc and style.css, either
# directly or in its immediate waybar/ child directory.
set -euo pipefail

CONFIG_HOME="$HOME/.config"
CACHE_DIR="$HOME/.cache/waybar-theme-switcher"
PROFILE_FILE="$CACHE_DIR/current_profile"
ROFI_THEME="$HOME/.config/rofi/theme-selector.rasi"
LAUNCHER="$HOME/.config/rofi/waybar-launcher.sh"

command -v rofi >/dev/null 2>&1 || {
  echo "Rofi is required to select a Waybar profile." >&2
  exit 1
}
command -v waybar >/dev/null 2>&1 || {
  echo "Waybar is required to apply a profile." >&2
  exit 1
}

is_profile() {
  [ -f "$1/config.jsonc" ] && [ -f "$1/style.css" ]
}

profiles=()
while IFS= read -r -d '' candidate; do
  if is_profile "$candidate"; then
    profiles+=("$candidate")
  elif is_profile "$candidate/waybar"; then
    profiles+=("$candidate/waybar")
  fi
done < <(find "$CONFIG_HOME" -maxdepth 1 -mindepth 1 -type d -iname 'waybar*' -print0 | sort -z)

if [ "${#profiles[@]}" -eq 0 ]; then
  rofi -e "No Waybar profiles found in $CONFIG_HOME"
  exit 0
fi

labels=()
for profile in "${profiles[@]}"; do
  labels+=("${profile#"$CONFIG_HOME/"}")
done

selected=$(printf '%s\n' "${labels[@]}" | rofi -dmenu \
  -p "Select Waybar Theme" \
  -theme "$ROFI_THEME" \
  -no-custom)

[ -z "$selected" ] && exit 0

for index in "${!labels[@]}"; do
  if [ "${labels[$index]}" = "$selected" ]; then
    mkdir -p "$CACHE_DIR"
    printf '%s\n' "${profiles[$index]}" >"$PROFILE_FILE"
    pkill -x waybar 2>/dev/null || true
    "$LAUNCHER" &
    exit 0
  fi
done

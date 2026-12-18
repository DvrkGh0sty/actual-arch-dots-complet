#!/usr/bin/env bash

# Launch the Waybar profile chosen by waybar-theme-switcher.sh.  Profiles may
# live directly in ~/.config/waybar* or one level below (for example,
# ~/.config/waybar2/waybar).
set -euo pipefail

CONFIG_HOME="$HOME/.config"
CACHE_DIR="$HOME/.cache/waybar-theme-switcher"
PROFILE_FILE="$CACHE_DIR/current_profile"
DEFAULT_PROFILE="$CONFIG_HOME/waybar"

is_profile() {
  [ -f "$1/config.jsonc" ] && [ -f "$1/style.css" ]
}

profile="$DEFAULT_PROFILE"
if [ -f "$PROFILE_FILE" ]; then
  saved_profile=$(<"$PROFILE_FILE")
  if is_profile "$saved_profile"; then
    profile="$saved_profile"
  fi
fi

exec waybar -c "$profile/config.jsonc" -s "$profile/style.css"

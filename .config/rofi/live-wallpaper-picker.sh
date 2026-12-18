#!/usr/bin/env bash
# Browse ~/Pictures/live-wallpapers, then set playback and sync Pywal.
set -euo pipefail

wallpaper_dir="${LIVE_WALLPAPER_DIR:-$HOME/Pictures/live-wallpapers}"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/live-wallpaper-picker"
theme="$HOME/.config/rofi/rofi-theme-switcher.rasi"
controller="$HOME/.config/live-wallpapers/livewallpaperctl"

for dependency in rofi ffmpeg; do
  command -v "$dependency" >/dev/null 2>&1 || {
    rofi -e "Missing required command: $dependency"
    exit 1
  }
done

if [[ ! -d "$wallpaper_dir" ]]; then
  rofi -e "Live wallpaper folder not found: $wallpaper_dir"
  exit 1
fi

mkdir -p "$cache_dir"
declare -a paths=()
declare -a labels=()
menu_file=$(mktemp)
trap 'rm -f "$menu_file"' EXIT

while IFS= read -r -d '' video; do
  relative=${video#"$wallpaper_dir"/}
  label=${relative%.*}
  # Include the category/subfolder in the label, so duplicate filenames are clear.
  key=$(printf '%s' "$video" | cksum | awk '{print $1}')
  thumbnail="$cache_dir/$key.jpg"
  if [[ ! -s "$thumbnail" || "$video" -nt "$thumbnail" ]]; then
    if ! ffmpeg -hide_banner -loglevel error -ss 2 -i "$video" -frames:v 1 \
      -vf 'scale=320:-2:flags=lanczos' -y "$thumbnail" 2>/dev/null; then
      ffmpeg -hide_banner -loglevel error -i "$video" -frames:v 1 \
        -vf 'scale=320:-2:flags=lanczos' -y "$thumbnail" 2>/dev/null || continue
    fi
  fi
  paths+=("$video")
  labels+=("$label")
  printf '%s\0icon\x1f%s\n' "$label" "$thumbnail" >>"$menu_file"
done < <(find "$wallpaper_dir" -type f \( \
  -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.gif' \
\) -print0 | sort -z)

if ((${#paths[@]} == 0)); then
  rofi -e "No supported videos found in $wallpaper_dir"
  exit 0
fi

selected=$(rofi -dmenu -i -p 'Live Wallpaper' -theme "$theme" -show-icons \
  -format s -no-custom <"$menu_file") || exit 0
[[ -n "$selected" ]] || exit 0

for index in "${!labels[@]}"; do
  if [[ "${labels[$index]}" == "$selected" ]]; then
    "$controller" set "${paths[$index]}"
    exit 0
  fi
done

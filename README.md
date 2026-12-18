# Ethan's Hyprland rice

This folder is the portable copy of the configs in `~/.config/{hypr,waybar,kitty,rofi,live-wallpapers}`.

## Install after cloning

```sh
git clone <your-repository-url> ~/rice
cd ~/rice
bash .install.sh
```

The installer installs packages on supported systems, backs up existing config directories under `~/.local/state/rice-backups/`, and copies this repo's configs into `~/.config/`. Review the monitor outputs and modes near the top of `~/.config/hypr/hyprland.lua` for your hardware. Add wallpaper images to `~/Pictures/Wallpapers` and videos to `~/Pictures/live-wallpapers`.

The config is tailored for Hyprland, Waybar, Rofi, Kitty, and Arch Linux. Live video wallpapers use mpvpaper and awww; packages may need manual installation on non-Arch distributions.

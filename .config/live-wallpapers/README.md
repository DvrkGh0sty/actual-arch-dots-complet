# Live wallpapers

This setup uses `mpvpaper` and a single selected video. It has no running
picker or indexer: playback starts only after you select a video. A small
Hyprland event watcher pauses only the output that has a mapped app window on
its active workspace; other outputs keep playing.

Choose a video and synchronise Pywal in one step:

```sh
~/.config/live-wallpapers/livewallpaperctl set /path/to/wallpaper.mp4
```

Or open the visual picker for `~/Pictures/live-wallpapers` with `Super+Shift+W`.
It shows video thumbnails and category names, then starts the selected video and
updates Pywal automatically.

Useful commands:

```sh
~/.config/live-wallpapers/livewallpaperctl status
~/.config/live-wallpapers/livewallpaperctl stop
~/.config/live-wallpapers/livewallpaperctl restart
```

Pywal derives colours from one 640px preview frame in `~/.cache/live-wallpapers`.
Each video has its own cached preview, so changing wallpapers always regenerates
or restores that video's own palette. The extracted still frame feeds Pywal,
Hyprlock, and the blurred Rofi background. Both Waybar profiles reload with the
new palette. The selected source is stored as a symlink in
`~/.local/state/live-wallpapers/current` and restored at Hyprland startup.

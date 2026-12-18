# Ethan's Arch Linux + Hyprland rice

A reproducible copy of my Arch Linux + Hyprland desktop.

- `.config/` — Hyprland, Waybar (three profiles), Kitty, Rofi, live wallpapers, fastfetch and pywal
- `.minecraft/` — Minecraft mods, resource packs, Xaero waypoints/map data and saves (LFS)
- `configs/` — shell and git dotfiles (`.zshrc`, `.p10k.zsh`, `.bashrc`, `.bash_profile`, `.gitconfig`)
- `Wallpapers/` and `live-wallpapers/` — static and video wallpapers (stored with Git LFS)
- `install.sh` — one-shot installer for a fresh Arch-based system

## Install

> The wallpapers and Minecraft data are tracked with Git LFS (~3.5 GB total).
> Install `git-lfs` before cloning, or run `git lfs install && git lfs pull`
> inside the clone.

```sh
sudo pacman -S --needed git git-lfs
git lfs install
git clone https://github.com/DvrkGh0sty/actual-arch-dots-complet.git ~/rice
cd ~/rice
./install.sh
```

What `install.sh` does:

1. Installs the official packages (Hyprland, portals, Waybar, Rofi, Kitty, Hyprlock,
   Hyprshot, awww, SwayNC, Blueman, Power Profiles Daemon, PulseAudio,
   NetworkManager, Bluetooth, fonts, zsh, git, GitHub CLI, Starship, etc.).
2. Bootstraps `yay` if no AUR helper exists and installs the two AUR packages
   (`python-pywal`, `mpvpaper`).
3. Backs up existing configs/dotfiles under `~/.local/state/rice-backups/<timestamp>/`
   and deploys everything into `~/.config/`, `~/.minecraft/` and `$HOME`.
4. Clones `oh-my-zsh` and `powerlevel10k`.
5. Copies the wallpapers into `~/Pictures/Wallpapers` and `~/Pictures/live-wallpapers`
   (existing files are not overwritten).
6. Selects the default live wallpaper, seeds pywal from its preview frame so the
   first login already has the same palette, and generates the blurred Rofi preview.
7. Enables NetworkManager, Bluetooth and Power Profiles Daemon; masks PipeWire's
   user units and enables PulseAudio, SwayNC and the gnome-keyring socket; sets
   zsh as the login shell.

### Options

```text
-y, --yes             Do not ask for confirmation.
    --dry-run         Print what would be done without changing anything.
    --skip-packages   Do not install packages.
    --skip-wallpapers Do not copy wallpapers/live videos to ~/Pictures.
    --skip-minecraft  Do not copy Minecraft mods/resource packs/Xaero/saves.
    --skip-services   Do not enable systemd services or change the login shell.
    --skip-shell      Do not install oh-my-zsh / powerlevel10k.
    --with-greeter    Install and enable cosmic-greeter as the display manager.
-h, --help            Show help.
```

Use `--with-greeter` on the first run if you want the same display manager as the
source machine. Without it, start Hyprland from a TTY or keep your existing DM.

## Waybar profiles

All three profiles under `~/.config/waybar*` are installed and can be switched
with `SUPER+SHIFT+R` (or `~/.config/rofi/waybar-theme-switcher.sh`):

| Profile | Description |
| --- | --- |
| `~/.config/waybar.bak` | Pywal pill bar, the profile running on the source machine (default) |
| `~/.config/waybar` | Catppuccin mechabar |
| `~/.config/waybar2` | Athena |

Restart the bar with `SUPER+R` or pick a profile with `SUPER+SHIFT+R`.

## Key bindings

| Keys | Action |
| --- | --- |
| `SUPER+Q` | Kitty terminal |
| `SUPER+D` | Rofi app launcher |
| `SUPER+E` | Dolphin |
| `SUPER+B` | Firefox |
| `SUPER+C` | Close window |
| `SUPER+F` | Fullscreen toggle |
| `SUPER+V` | Toggle floating |
| `SUPER+P` | Pseudo-tile |
| `SUPER+J` | Toggle split |
| `SUPER+L` | Lock (hyprlock) |
| `SUPER+M` | Exit Hyprland (`hyprshutdown` if installed) |
| `SUPER+R` | Restart Waybar |
| `SUPER+T` / `SUPER+SHIFT+T` | Static wallpaper + theme picker (awww + pywal) |
| `SUPER+SHIFT+W` | Live wallpaper picker (mpvpaper + pywal) |
| `SUPER+SHIFT+R` | Waybar profile switcher |
| `SUPER+SHIFT+S` | Screenshot a region (hyprshot) |
| `SUPER+SHIFT+M` | Move window to special workspace (`magic`) |
| `SUPER+S` | Toggle special workspace (`magic`) |
| `SUPER+1..0` | Switch workspace |
| `SUPER+SHIFT+1..0` | Move window to workspace |
| `ALT+Tab` | Cycle windows |
| `SUPER+mouse` | Focus, scroll workspaces, drag and resize windows |

## Notes

- **Monitors:** the rules at the top of `~/.config/hypr/hyprland.lua` are written
  for `DP-2`, `DP-3` (1600x900) and `eDP-1` (1920x1080, 1.5 scale). Any other output
  falls back to its preferred mode, so the rice still starts on different hardware;
  edit the names/resolutions for your setup (`hyprctl monitors`).
- **Audio:** PulseAudio is the active sound server, matching the source machine.
  PipeWire/WirePlumber stay installed because the Hyprland portal depends on
  PipeWire, but the user units `pipewire.service` and `pipewire.socket` are masked
  so they cannot compete with PulseAudio.
- **Waybar2 shortcuts:** the Athena profile's app buttons call `kitty`, `firefox`,
  `blueman-manager`, `code`, `obsidian`, `onlyoffice-desktopeditors`, `thunar` and
  `spotify`. Only the core apps (Kitty, Firefox, Blueman, plus Dolphin/mpv) are
  installed by `install.sh`; the other launchers are optional personal apps (some
  are AUR-only), matching the source machine where several are not installed
  either.
- **Live wallpaper:** the default selected video is
  `black-white/rengoku-death-kimetsu-no-yaiba-moewalls-com.mp4`. It is restored at
  Hyprland startup by `livewallpaperctl restore`, and pywal is seeded from the same
  frame so the initial palette matches.
- **Pywal:** colours are generated into `~/.cache/wal/` from the custom template
  `.config/wal/templates/colors-hyprland.lua`. `hyprland.lua` has Catppuccin
  fallback colours if the cache is missing.
- **Rofi/Kitty:** both import pywal's generated colours; the installer seeds pywal
  so they work before the first wallpaper change.
- **Git:** `~/.gitconfig` uses `gh` as the GitHub credential helper. Run
  `gh auth login` once after installing.
- **Minecraft:** the repo bundles only `mods`, `resourcepacks`, `xaero`,
  `XaeroWaypoints_BACKUP240807` and `saves` from `~/.minecraft`. Launcher files
  (`assets`, `libraries`, `runtime`, `versions`), `config`, `shaderpacks`,
  screenshots, world backups and account/session files are intentionally not
  included. `install.sh` backs up and replaces those five folders; use
  `--skip-minecraft` to skip them.
- **Leftovers not included:** Neovim, cava, mpv, mimeapps, Dolphin session and
  other personal application configs are intentionally not part of this rice.

## Repository layout

```text
.config/
  fastfetch/  hypr/  kitty/  live-wallpapers/  rofi/  wal/
  waybar/  waybar.bak/  waybar2/
.local/share/fastfetch/ascii/   fastfetch logo files
.minecraft/
  mods/  resourcepacks/  saves/  xaero/  XaeroWaypoints_BACKUP240807/   (LFS)
configs/
  bash_profile  bashrc  gitconfig  p10k.zsh  zshrc
Wallpapers/         static wallpapers (LFS)
live-wallpapers/    video wallpapers (LFS)
install.sh
```

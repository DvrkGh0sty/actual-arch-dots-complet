#!/usr/bin/env bash
#
# install.sh — replicate Ethan's Arch Linux + Hyprland rice.
#
# Run from the cloned repository as your regular user:
#   ./install.sh
#
# Options:
#   -y, --yes             Do not ask for confirmation.
#       --dry-run         Print what would be done without changing anything.
#       --skip-packages   Do not install packages.
#       --skip-wallpapers Do not copy wallpapers/live videos to ~/Pictures (~1.2 GB).
#       --skip-minecraft  Do not copy Minecraft mods/resource packs/Xaero/saves (~2.3 GB).
#       --skip-services   Do not enable systemd services or change the login shell.
#       --skip-shell      Do not install oh-my-zsh / powerlevel10k.
#       --with-greeter    Install and enable cosmic-greeter as the display manager.
#   -h, --help            Show this help.

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="$HOME/.config"
CACHE_HOME="$HOME/.cache"
STATE_HOME="$HOME/.local/state"
STAMP="$(date +%Y%m%d-%H%M%S)"
if [[ -e "$STATE_HOME/rice-backups/$STAMP" ]]; then
  STAMP="$STAMP-$$"
fi
BACKUP_DIR="$STATE_HOME/rice-backups/$STAMP"

ASSUME_YES=0
DRY_RUN=0
SKIP_PACKAGES=0
SKIP_WALLPAPERS=0
SKIP_MINECRAFT=0
SKIP_SERVICES=0
SKIP_SHELL=0
WITH_GREETER=0

# The live wallpaper that is selected on Ethan's machine. If it is available
# it is used to seed pywal so a fresh install starts with the same palette.
DEFAULT_LIVE_VIDEO="black-white/rengoku-death-kimetsu-no-yaiba-moewalls-com.mp4"

if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_BLUE=$'\033[34m'
  C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
else
  C_RESET='' C_BOLD='' C_BLUE='' C_YELLOW='' C_RED='' C_GREEN=''
fi

log()  { printf '%s==>%s %s\n' "$C_BLUE$C_BOLD" "$C_RESET" "$*"; }
ok()   { printf '%s  ok%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%swarn%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()  { printf '%serror%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

usage() {
  sed -n '3,/^$/{ s/^# \{0,1\}//; p; }' "$0"
}

run() {
  if (( DRY_RUN )); then
    printf '  [dry-run]'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

confirm() {
  if (( ASSUME_YES || DRY_RUN )); then
    return 0
  fi
  local reply
  read -r -p "$1 [Y/n] " reply
  [[ -z "$reply" || "$reply" =~ ^[Yy] ]]
}

parse_args() {
  while (($#)); do
    case "$1" in
      -y|--yes)           ASSUME_YES=1 ;;
      --dry-run)          DRY_RUN=1 ;;
      --skip-packages)    SKIP_PACKAGES=1 ;;
      --skip-wallpapers)  SKIP_WALLPAPERS=1 ;;
      --skip-minecraft)   SKIP_MINECRAFT=1 ;;
      --skip-services)    SKIP_SERVICES=1 ;;
      --skip-shell)       SKIP_SHELL=1 ;;
      --with-greeter)     WITH_GREETER=1 ;;
      -h|--help)          usage; exit 0 ;;
      *)                  die "Unknown option: $1 (try --help)" ;;
    esac
    shift
  done
}

preflight() {
  (( EUID != 0 )) || die "Run as your regular user, not root. The script calls sudo when needed."
  [[ -d "$HOME" ]] || die "HOME is not a directory: $HOME"
  [[ -f "$ROOT/.config/hypr/hyprland.lua" ]] ||
    die "Run this script from the rice repository (missing .config/hypr/hyprland.lua)."

  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
  fi

  case "${ID:-unknown}" in
    arch|manjaro|endeavouros|garuda|cachyos) ;;
    *)
      if (( SKIP_PACKAGES )); then
        warn "Unsupported distribution (${PRETTY_NAME:-${ID:-unknown}}); continuing because --skip-packages was given."
      else
        die "This installer supports Arch-based systems only (detected: ${PRETTY_NAME:-${ID:-unknown}}). Use --skip-packages to deploy configs only."
      fi
      ;;
  esac

  if (( DRY_RUN )); then
    log "Dry run: no files, packages or services will be changed."
  else
    log "Rice root: $ROOT"
    log "Target home: $HOME"
    confirm "Install packages and deploy this rice? Existing configs will be backed up." ||
      die "Aborted."
  fi
}

# Restore pywal's postrun hooks if the installer is interrupted while seeding.
restore_wal_postrun() {
  local f
  for f in "$CONFIG_HOME/wal/postrun" "$CONFIG_HOME/wal/postrun.sh"; do
    if [[ -e "$f.rice-install" && ! -e "$f" ]]; then
      mv "$f.rice-install" "$f"
    fi
  done
}
trap restore_wal_postrun EXIT

hide_wal_postrun() {
  local f
  for f in "$CONFIG_HOME/wal/postrun" "$CONFIG_HOME/wal/postrun.sh"; do
    if [[ -e "$f" ]]; then
      mv "$f" "$f.rice-install"
    fi
  done
}

# ──────────────────────────────────────────────────────────────
# Packages
# ──────────────────────────────────────────────────────────────

install_packages() {
  if (( SKIP_PACKAGES )); then
    log "Skipping package installation."
    return 0
  fi

  local packages=(
    # Hyprland and the Wayland desktop
    hyprland
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    waybar
    rofi
    kitty
    hyprlock
    hyprshot
    hyprlauncher
    awww
    swaync
    power-profiles-daemon
    blueman
    networkmanager
    network-manager-applet
    bluez
    bluez-utils
    # Audio (pulseaudio is the active sound server; pipewire stays for screencast)
    pipewire
    wireplumber
    pulseaudio
    pulseaudio-alsa
    pulseaudio-bluetooth
    pulseaudio-jack
    alsa-utils
    sof-firmware
    rtkit
    brightnessctl
    playerctl
    pavucontrol
    # Apps
    dolphin
    firefox
    mpv
    # Rice tooling
    libnotify
    jq
    socat
    ffmpeg
    imagemagick
    python-colorthief
    fzf
    grim
    slurp
    wl-clipboard
    pacman-contrib
    fastfetch
    xdg-user-dirs
    gnome-keyring
    polkit-kde-agent
    # Fonts used by Waybar, Kitty and Hyprlock fallbacks
    ttf-googlesanscode-nerd
    ttf-jetbrains-mono
    ttf-jetbrains-mono-nerd
    otf-commit-mono-nerd
    gnu-free-fonts
    # Shell and git
    zsh
    git
    git-lfs
    github-cli
    starship
    base-devel
  )

  log "Installing official repository packages..."
  run sudo pacman -S --needed --noconfirm "${packages[@]}"

  if (( WITH_GREETER )); then
    log "Installing cosmic-greeter..."
    run sudo pacman -S --needed --noconfirm cosmic-greeter
  fi

  # AUR packages: python-pywal moved to the AUR and mpvpaper is AUR-only.
  local aur_helper=""
  if command -v yay >/dev/null 2>&1; then
    aur_helper=yay
  elif command -v paru >/dev/null 2>&1; then
    aur_helper=paru
  fi

  if [[ -z "$aur_helper" ]]; then
    log "No AUR helper found; building yay from the AUR..."
    run sudo pacman -S --needed --noconfirm base-devel git
    if (( DRY_RUN )); then
      printf '  [dry-run] git clone --depth=1 https://aur.archlinux.org/yay.git <tmp>/yay\n'
      printf '  [dry-run] (cd <tmp>/yay && makepkg -si --noconfirm)\n'
      aur_helper=yay
    else
      local tmp
      tmp="$(mktemp -d)"
      git clone --depth=1 https://aur.archlinux.org/yay.git "$tmp/yay"
      (cd "$tmp/yay" && makepkg -si --noconfirm)
      rm -rf "$tmp"
      aur_helper=yay
    fi
  fi

  log "Installing AUR packages with $aur_helper..."
  run "$aur_helper" -S --needed --noconfirm python-pywal mpvpaper

  if (( ! DRY_RUN )); then
    fc-cache -f >/dev/null 2>&1 || true
  else
    run fc-cache -f
  fi
}

# ──────────────────────────────────────────────────────────────
# Configs and dotfiles
# ──────────────────────────────────────────────────────────────

backup_path() {
  local target="$1" name="$2"
  [[ -e "$target" || -L "$target" ]] || return 0
  if (( DRY_RUN )); then
    log "[dry-run] backup $target -> $BACKUP_DIR/$name"
    return 0
  fi
  mkdir -p "$(dirname -- "$BACKUP_DIR/$name")"
  mv "$target" "$BACKUP_DIR/$name"
  log "Backed up $target -> $BACKUP_DIR/$name"
}

deploy_config_dir() {
  local name="$1"
  local src="$ROOT/.config/$name"
  local dest="$CONFIG_HOME/$name"

  [[ -d "$src" ]] || { warn "Missing repo config: .config/$name"; return 0; }

  backup_path "$dest" "config/$name"
  run mkdir -p "$CONFIG_HOME"
  run cp -a "$src" "$dest"
  if (( ! DRY_RUN )); then
    rm -rf "$dest/.git"
  fi
  ok "Deployed ~/.config/$name"
}

deploy_configs() {
  log "Deploying configs to ~/.config..."
  local dirs=(
    hypr
    waybar
    waybar.bak
    waybar2
    kitty
    rofi
    live-wallpapers
    fastfetch
    wal
  )
  local dir
  for dir in "${dirs[@]}"; do
    deploy_config_dir "$dir"
  done

  if (( ! DRY_RUN )); then
    chmod +x "$CONFIG_HOME/live-wallpapers/livewallpaperctl" 2>/dev/null || true
    chmod +x "$CONFIG_HOME/rofi/"*.sh 2>/dev/null || true
    chmod +x "$CONFIG_HOME/waybar/scripts/"* 2>/dev/null || true
    chmod +x "$CONFIG_HOME/wal/postrun" "$CONFIG_HOME/wal/postrun.sh" 2>/dev/null || true
  fi

  # Match the profile that is active on Ethan's machine. Keep an existing
  # choice if the profile file is already populated and valid.
  local profile_file="$CACHE_HOME/waybar-theme-switcher/current_profile"
  if [[ ! -s "$profile_file" ]]; then
    run mkdir -p "$(dirname -- "$profile_file")"
    if (( DRY_RUN )); then
      log "[dry-run] write default Waybar profile: $CONFIG_HOME/waybar.bak"
    else
      printf '%s\n' "$CONFIG_HOME/waybar.bak" >"$profile_file"
      ok "Default Waybar profile: waybar.bak"
    fi
  fi
}

deploy_dotfiles() {
  log "Deploying shell and git dotfiles..."
  local file
  for file in zshrc bashrc bash_profile p10k.zsh gitconfig; do
    local src="$ROOT/configs/$file"
    local dest="$HOME/.$file"
    [[ -f "$src" ]] || { warn "Missing repo dotfile: configs/$file"; continue; }
    backup_path "$dest" "dotfiles/$file"
    run install -m 0644 "$src" "$dest"
    ok "Deployed ~/.$file"
  done
}

deploy_local_share() {
  local src="$ROOT/.local/share/fastfetch"
  local dest="$HOME/.local/share/fastfetch"
  [[ -d "$src" ]] || return 0
  log "Deploying fastfetch ascii logos..."
  backup_path "$dest" "local/share/fastfetch"
  run mkdir -p "$HOME/.local/share"
  run cp -a "$src" "$dest"
  ok "Deployed ~/.local/share/fastfetch"
}

deploy_minecraft() {
  if (( SKIP_MINECRAFT )); then
    log "Skipping Minecraft files (--skip-minecraft)."
    return 0
  fi
  [[ -d "$ROOT/.minecraft" ]] || return 0

  check_lfs minecraft
  local dirs=(mods resourcepacks xaero XaeroWaypoints_BACKUP240807 saves)
  local name src dest
  log "Deploying Minecraft mods, resource packs, Xaero data and saves..."
  run mkdir -p "$HOME/.minecraft"
  for name in "${dirs[@]}"; do
    src="$ROOT/.minecraft/$name"
    dest="$HOME/.minecraft/$name"
    [[ -d "$src" ]] || continue
    backup_path "$dest" "minecraft/$name"
    run cp -a "$src" "$dest"
    ok "Deployed ~/.minecraft/$name"
  done
}

# ──────────────────────────────────────────────────────────────
# Shell, wallpapers, pywal seed
# ──────────────────────────────────────────────────────────────

setup_shell() {
  if (( SKIP_SHELL )); then
    log "Skipping oh-my-zsh / powerlevel10k."
    return 0
  fi

  if ! command -v git >/dev/null 2>&1; then
    warn "git is not installed; skipping oh-my-zsh / powerlevel10k."
    return 0
  fi

  if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    log "Cloning oh-my-zsh..."
    run git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
  fi

  if [[ ! -d "$HOME/powerlevel10k" ]]; then
    log "Cloning powerlevel10k..."
    run git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$HOME/powerlevel10k"
  fi
}

pull_lfs_if_pointer() {
  local sample="$1" label="$2"
  [[ -n "$sample" && -f "$sample" ]] || return 0
  if head -c 200 "$sample" 2>/dev/null | grep -q 'git-lfs.github.com/spec'; then
    warn "$label are Git LFS pointer files."
    if (( DRY_RUN )); then
      log "[dry-run] git -C $ROOT lfs install --local && git -C $ROOT lfs pull"
      return 0
    fi
    command -v git-lfs >/dev/null 2>&1 ||
      die "git-lfs is required to download the $label. Install git-lfs and run: git -C $ROOT lfs pull"
    [[ -d "$ROOT/.git" ]] ||
      die "The $label are LFS pointers and $ROOT is not a git clone. Re-clone with 'git lfs install && git clone ...'."
    git -C "$ROOT" lfs install --local
    git -C "$ROOT" lfs pull
  fi
}

check_lfs() {
  local scope="${1:-all}"
  if [[ "$scope" == "all" || "$scope" == "wallpapers" ]]; then
    pull_lfs_if_pointer "$ROOT/Wallpapers/Black-White/10.1.png" "Wallpapers"
  fi
  if [[ "$scope" == "all" || "$scope" == "minecraft" ]]; then
    local sample
    sample="$(find "$ROOT/.minecraft/mods" -maxdepth 1 -type f -name '*.jar' -print -quit 2>/dev/null || true)"
    pull_lfs_if_pointer "$sample" "Minecraft files"
  fi
}

copy_wallpapers() {
  if (( SKIP_WALLPAPERS )); then
    log "Skipping wallpapers (--skip-wallpapers)."
    return 0
  fi

  check_lfs wallpapers
  log "Copying wallpapers and live wallpapers to ~/Pictures (this can take a while)..."
  run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/live-wallpapers"
  run cp -an "$ROOT/Wallpapers/." "$HOME/Pictures/Wallpapers/"
  run cp -an "$ROOT/live-wallpapers/." "$HOME/Pictures/live-wallpapers/"
  ok "Wallpapers copied (existing files were not overwritten)."
}

make_rofi_preview() {
  local image="$1"
  [[ -f "$image" ]] || return 0
  if (( DRY_RUN )); then
    log "[dry-run] generate ~/.cache/wal/rofi-preview.jpg from $image"
    return 0
  fi
  if command -v magick >/dev/null 2>&1; then
    magick "$image" -resize '1920x1080^' -gravity center -extent 1920x1080 \
      -blur 0x18 -quality 82 "$CACHE_HOME/wal/rofi-preview.jpg" >/dev/null 2>&1 || true
  elif command -v convert >/dev/null 2>&1; then
    convert "$image" -resize '1920x1080^' -gravity center -extent 1920x1080 \
      -blur 0x18 -quality 82 "$CACHE_HOME/wal/rofi-preview.jpg" >/dev/null 2>&1 || true
  fi
}

run_wal() {
  local image="$1"
  hide_wal_postrun
  if ! wal -n -i "$image" >/dev/null 2>&1; then
    warn "Pywal failed to generate colours from $image"
    restore_wal_postrun
    return 1
  fi
  restore_wal_postrun
  return 0
}

seed_pywal() {
  if (( DRY_RUN )); then
    log "[dry-run] position the live wallpaper and seed pywal from its preview frame"
  fi

  command -v wal >/dev/null 2>&1 || {
    warn "wal (python-pywal) is not installed; skipping pywal seed."
    warn "Hyprland has fallback colours, but run 'wal -i <image>' after installing pywal."
    return 0
  }

  # 1. Prefer the live video that is active on the source machine.
  local video=""
  local candidate
  for candidate in \
    "$HOME/Pictures/live-wallpapers/$DEFAULT_LIVE_VIDEO" \
    "$ROOT/live-wallpapers/$DEFAULT_LIVE_VIDEO"; do
    if [[ -f "$candidate" && ! -L "$candidate" ]]; then
      video="$candidate"
      break
    fi
  done
  if [[ -z "$video" ]]; then
    video="$(find "$HOME/Pictures/live-wallpapers" "$ROOT/live-wallpapers" \
      -type f -iname '*.mp4' 2>/dev/null | sort | head -n1 || true)"
  fi

  if [[ -n "$video" ]] && command -v ffmpeg >/dev/null 2>&1; then
    run mkdir -p "$STATE_HOME/live-wallpapers" "$CACHE_HOME/live-wallpapers" "$CACHE_HOME/wal"
    if (( DRY_RUN )); then
      log "[dry-run] link $STATE_HOME/live-wallpapers/current -> $video"
      log "[dry-run] create preview frame and run: wal -n -i <preview>"
      log "[dry-run] generate ~/.cache/wal/rofi-preview.jpg"
      return 0
    fi

    ln -sfn "$video" "$STATE_HOME/live-wallpapers/current"
    local preview_id preview
    preview_id="$(printf '%s' "$video" | cksum | awk '{print $1}')"
    preview="$CACHE_HOME/live-wallpapers/pywal-preview-$preview_id.jpg"
    if ffmpeg -hide_banner -loglevel error -ss 00:00:02 -i "$video" \
      -frames:v 1 -vf 'scale=640:-2:flags=lanczos' -y "$preview" 2>/dev/null; then
      ln -sfn "$preview" "$CACHE_HOME/wal/current-wallpaper"
      if run_wal "$preview"; then
        make_rofi_preview "$preview"
        ok "Seeded pywal from live wallpaper: $(basename -- "$video")"
        return 0
      fi
    else
      warn "Could not extract a frame from $video; falling back to a static wallpaper."
    fi
  fi

  # 2. Fallback: seed from a static wallpaper.
  local image
  image="$(find "$HOME/Pictures/Wallpapers" "$ROOT/Wallpapers" -type f \( \
    -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \
    \) 2>/dev/null | sort | head -n1 || true)"
  [[ -n "$image" ]] || { warn "No wallpaper image found; skipping pywal seed."; return 0; }

  if (( DRY_RUN )); then
    log "[dry-run] link $CACHE_HOME/wal/current-wallpaper -> $image"
    log "[dry-run] run: wal -n -i $image"
    return 0
  fi

  mkdir -p "$CACHE_HOME/wal"
  ln -sfn "$image" "$CACHE_HOME/wal/current-wallpaper"
  if run_wal "$image"; then
    make_rofi_preview "$image"
    ok "Seeded pywal from static wallpaper: $(basename -- "$image")"
  fi
}

# ──────────────────────────────────────────────────────────────
# Services
# ──────────────────────────────────────────────────────────────

setup_services() {
  if (( SKIP_SERVICES )); then
    log "Skipping services and login-shell change."
    return 0
  fi

  log "Enabling system services..."
  run sudo systemctl enable --now NetworkManager || warn "Could not enable NetworkManager."
  run sudo systemctl enable --now bluetooth || warn "Could not enable bluetooth."
  run sudo systemctl enable --now power-profiles-daemon.service ||
    warn "Could not enable power-profiles-daemon.service."

  log "Configuring user services..."
  # PulseAudio is the sound server. PipeWire stays installed because
  # xdg-desktop-portal-hyprland depends on it, but its user units are masked
  # so it cannot start alongside PulseAudio (matches the source machine).
  run systemctl --user mask --now pipewire.socket pipewire.service ||
    warn "Could not mask PipeWire user units; PulseAudio may conflict."
  run systemctl --user enable --now pulseaudio.socket pulseaudio.service ||
    warn "Could not enable pulseaudio user units (run inside your graphical session)."
  run systemctl --user enable --now swaync.service ||
    warn "Could not enable swaync.service (run inside your graphical session)."
  run systemctl --user enable --now gnome-keyring-daemon.socket ||
    warn "Could not enable gnome-keyring-daemon.socket."

  if (( WITH_GREETER )); then
    run sudo systemctl enable --force cosmic-greeter.service ||
      warn "Could not enable cosmic-greeter.service."
  fi

  # Make zsh the login shell.
  local zsh_bin current_shell user_name
  user_name="$(id -un)"
  zsh_bin="$(command -v zsh || true)"
  current_shell="$(getent passwd "$user_name" | cut -d: -f7)"
  if [[ -n "$zsh_bin" && "$current_shell" != "$zsh_bin" ]]; then
    log "Changing login shell for $user_name to $zsh_bin..."
    run sudo chsh -s "$zsh_bin" "$user_name" || warn "Could not change login shell."
  fi

  if (( ! DRY_RUN )) && command -v xdg-user-dirs-update >/dev/null 2>&1; then
    xdg-user-dirs-update >/dev/null 2>&1 || true
  fi
}

# ──────────────────────────────────────────────────────────────
# Main
# ──────────────────────────────────────────────────────────────

main() {
  parse_args "$@"
  preflight

  install_packages
  deploy_configs
  deploy_dotfiles
  deploy_local_share
  deploy_minecraft
  run mkdir -p "$HOME/.local/bin"
  setup_shell
  copy_wallpapers
  seed_pywal
  setup_services

  if (( DRY_RUN )); then
    printf '\n%sDry run complete.%s No changes were made.\n' "$C_BOLD" "$C_RESET"
    return 0
  fi

  printf '\n%s=== Rice installed ===%s\n\n' "$C_GREEN$C_BOLD" "$C_RESET"
  cat <<EOF
Waybar profiles installed:
  ~/.config/waybar       Catppuccin mechabar
  ~/.config/waybar.bak   pywal pill bar (default, the profile running on the source machine)
  ~/.config/waybar2      Athena
Switch profiles with SUPER+SHIFT+R. Restart the bar with SUPER+R.

Next steps:
  1. Log out and log back in (or reboot) and select Hyprland.
     If you do not already have a display manager, either start Hyprland from a TTY
     or rerun this script with --with-greeter (installs cosmic-greeter).
  2. Check the monitor rules at the top of ~/.config/hypr/hyprland.lua. They are
     written for DP-2, DP-3 and eDP-1; any other output falls back to preferred mode.
  3. Optional: run 'gh auth login' so GitHub's git credential helper works.
  4. Backups of anything replaced are in:
       $BACKUP_DIR

Key bindings:
  SUPER+Q            Kitty terminal
  SUPER+D            Rofi app launcher
  SUPER+E            Dolphin
  SUPER+B            Firefox
  SUPER+C            Close window
  SUPER+F            Fullscreen toggle
  SUPER+V            Toggle floating
  SUPER+P            Pseudo-tile
  SUPER+J            Toggle split
  SUPER+L            Lock (hyprlock)
  SUPER+M            Exit Hyprland (hyprshutdown if installed)
  SUPER+R            Restart Waybar
  SUPER+T            Static wallpaper + theme picker
  SUPER+SHIFT+T      Static wallpaper + theme picker
  SUPER+SHIFT+W      Live wallpaper picker
  SUPER+SHIFT+R      Waybar profile switcher
  SUPER+SHIFT+S      Screenshot a region (hyprshot)
  SUPER+SHIFT+M      Move window to special workspace (magic)
  SUPER+S            Toggle special workspace (magic)
  SUPER+1..0         Switch workspace
  SUPER+SHIFT+1..0   Move window to workspace
  SUPER+mouse        Focus / scroll workspaces, drag and resize windows
  ALT+Tab            Cycle windows
EOF
}

main "$@"

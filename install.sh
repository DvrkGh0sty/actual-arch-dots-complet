#!/usr/bin/env bash
# Install script for Ethan's Hyprland rice
# Run after cloning: bash install.sh
# This script installs packages, deploys configs, sets up dotfiles, and prepares the environment.

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
STAMP="$(date +%Y%m%d-%H%M%S)"

if (( EUID == 0 )); then
    echo 'Run as your regular user, not root.' >&2
    exit 1
fi

# ──────────────────────────────────────────────────────────────
# Package installation (Arch/Manjaro/EndeavourOS, Debian/Ubuntu, Fedora)
# ──────────────────────────────────────────────────────────────

install_packages() {
    if [[ -r /etc/os-release ]]; then . /etc/os-release; else ID=unknown; fi

    case "${ID:-unknown}" in
        arch|manjaro|endeavouros)
            echo "Installing packages for Arch-based system..."
            core=(
                hyprland waybar rofi-wayland kitty hyprlock hyprshot brightnessctl playerctl
                pipewire pipewire-pulse wireplumber networkmanager network-manager-applet bluez bluez-utils
                libnotify jq ffmpeg imagemagick python-pywal mpv pacman-contrib
                fzf brightnessctl grim slurp wl-clipboard
                dolphin firefox
                ttf-jetbrains-mono-nerd ttf-firacode-nerd noto-fonts-emoji
                awww mpvpaper
            )
            sudo pacman -S --needed "${core[@]}"

            # AUR packages
            aur=""
            command -v yay >/dev/null && aur=yay
            [[ -n "$aur" ]] || { command -v paru >/dev/null && aur=paru; }
            if [[ -n "$aur" ]]; then
                "$aur" -S --needed \
                    hyprlauncher \
                    swww \
                    wlogout \
                    nwg-look \
                    google-chrome \
                    visual-studio-code-bin \
                    ttf-ms-fonts
            else
                echo 'AUR helper missing; install hyprlauncher, swww, wlogout, nwg-look, google-chrome, vscode, ttf-ms-fonts manually if desired.'
            fi
            ;;
        debian|ubuntu|linuxmint|pop)
            echo "Installing packages for Debian/Ubuntu-based system..."
            sudo apt update
            sudo apt install -y \
                hyprland waybar rofi kitty brightnessctl playerctl pipewire pipewire-pulse \
                wireplumber network-manager-gnome bluez libnotify-bin jq ffmpeg imagemagick mpv \
                fzf grim slurp wl-clipboard \
                dolphin firefox \
                fonts-jetbrains-mono fonts-firacode fonts-noto-color-emoji
            echo 'Install Hyprlock, Hyprshot, mpvpaper, awww, Pywal, hyprlauncher, swww, wlogout, nwg-look manually for your release.'
            ;;
        fedora)
            echo "Installing packages for Fedora..."
            sudo dnf install -y \
                hyprland waybar rofi kitty brightnessctl playerctl pipewire wireplumber \
                NetworkManager-applet bluez libnotify jq ffmpeg ImageMagick mpv \
                fzf grim slurp wl-clipboard \
                dolphin firefox \
                jetbrains-mono-fonts fira-code-fonts google-noto-emoji-fonts
            echo 'Install Hyprlock, Hyprshot, mpvpaper, awww, Pywal, hyprlauncher, swww, wlogout, nwg-look manually for your release.'
            ;;
        *)
            echo "No automatic package list for ${PRETTY_NAME:-$ID}; install dependencies listed in README.md."
            ;;
    esac
}

# ──────────────────────────────────────────────────────────────
# Config deployment
# ──────────────────────────────────────────────────────────────

deploy_configs() {
    echo "Deploying configuration directories..."
    mkdir -p "$CONFIG_HOME" "$STATE_HOME" "$CACHE_HOME" \
        "$HOME/Pictures/Wallpapers" "$HOME/Pictures/live-wallpapers" \
        "$HOME/.local/bin" "$HOME/.local/state/rice-backups"

    backup="$HOME/.local/state/rice-backups/$STAMP"
    config_dirs=(hypr waybar kitty rofi live-wallpapers fastfetch)

    for dir in "${config_dirs[@]}"; do
        if [[ -e "$CONFIG_HOME/$dir" ]]; then
            mkdir -p "$backup"
            mv "$CONFIG_HOME/$dir" "$backup/$dir"
            echo "Backed up existing $dir to $backup/$dir"
        fi
        cp -a "$ROOT/.config/$dir" "$CONFIG_HOME/$dir"
        echo "Installed $dir"
    done

    # Make scripts executable
    chmod +x "$CONFIG_HOME/live-wallpapers/livewallpaperctl" 2>/dev/null || true
    chmod +x "$CONFIG_HOME/rofi/"*.sh 2>/dev/null || true
    chmod +x "$CONFIG_HOME/waybar/scripts/"* 2>/dev/null || true

    # Create waybar tokens directory structure
    mkdir -p "$CONFIG_HOME/waybar/tokens/display-colors"
}

# ──────────────────────────────────────────────────────────────
# Dotfiles (shell, git, etc.)
# ──────────────────────────────────────────────────────────────

deploy_dotfiles() {
    echo "Deploying dotfiles..."

    # .zshrc
    if [[ -f "$HOME/.zshrc" && ! -L "$HOME/.zshrc" ]]; then
        cp "$HOME/.zshrc" "$HOME/.zshrc.backup.$STAMP"
        echo "Backed up existing .zshrc"
    fi
    cat > "$HOME/.zshrc" <<'ZSHRC'
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

plugins=(git)

source $ZSH/oh-my-zsh.sh

# Powerlevel10k
source ~/powerlevel10k/powerlevel10k.zsh-theme

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Pywal + Hyprland reload
wal() {
    command wal "$@" && hyprctl reload
}

export PATH="$HOME/.local/bin:$PATH"

eval "$(starship init zsh)"

# opencode
export PATH=/home/ethan/.opencode/bin:$PATH

# kilo
export PATH=/home/ethan/.kilo/bin:$PATH

# Antigravity
export PATH="/home/ethan/.local/bin:$PATH"
ZSHRC

    # .p10k.zsh (copy from rice if exists, otherwise user runs p10k configure)
    if [[ -f "$ROOT/configs/p10k.zsh" ]]; then
        cp "$ROOT/configs/p10k.zsh" "$HOME/.p10k.zsh"
    elif [[ ! -f "$HOME/.p10k.zsh" ]]; then
        echo "Run 'p10k configure' after install to set up Powerlevel10k."
    fi

    # .gitconfig
    if [[ -f "$HOME/.gitconfig" && ! -L "$HOME/.gitconfig" ]]; then
        cp "$HOME/.gitconfig" "$HOME/.gitconfig.backup.$STAMP"
    fi
    cat > "$HOME/.gitconfig" <<'GITCONFIG'
[user]
	name = Ethan
	email = mutsvairoethan@gmail.com
GITCONFIG

    # .bashrc and .bash_profile (minimal, source .zshrc if desired)
    for f in .bashrc .bash_profile; do
        if [[ -f "$HOME/$f" && ! -L "$HOME/$f" ]]; then
            cp "$HOME/$f" "$HOME/$f.backup.$STAMP"
        fi
    done

    echo "Dotfiles deployed."
}

# ──────────────────────────────────────────────────────────────
# Additional setup
# ──────────────────────────────────────────────────────────────

setup_extras() {
    echo "Setting up additional components..."

    # Oh My Zsh
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        echo "Installing Oh My Zsh..."
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
            sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    fi

    # Powerlevel10k
    if [[ ! -d "$HOME/powerlevel10k" ]]; then
        echo "Installing Powerlevel10k..."
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$HOME/powerlevel10k"
    fi

    # Starship
    if ! command -v starship >/dev/null 2>&1; then
        echo "Installing Starship..."
        curl -sS https://starship.rs/install.sh | sh -s -- -y
    fi

    # Enable services
    sudo systemctl enable --now NetworkManager bluetooth 2>/dev/null || true

    # Create wallpaper directories
    mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/live-wallpapers"

    echo "Additional setup complete."
}

# ──────────────────────────────────────────────────────────────
# Main
# ──────────────────────────────────────────────────────────────

main() {
    echo "=== Ethan's Hyprland Rice Installer ==="
    echo "Root: $ROOT"
    echo "Config home: $CONFIG_HOME"
    echo

    install_packages
    echo
    deploy_configs
    echo
    deploy_dotfiles
    echo
    setup_extras
    echo

    cat <<'EOF'
=== Installation Complete ===

Next steps:
1. REVIEW MONITOR SETTINGS: Edit ~/.config/hypr/hyprland.lua (lines 17-36)
   - Change DP-2, DP-3, eDP-1 to your actual monitor names (run `hyprctl monitors`)
   - Adjust resolutions, positions, and scaling for your hardware

2. Add wallpapers:
   - Static: ~/Pictures/Wallpapers/ (organize in subdirectories for themes)
   - Live/video: ~/Pictures/live-wallpapers/

3. Run 'p10k configure' to set up Powerlevel10k prompt (if not already done)

4. Log out, select Hyprland in your display manager (SDDM/GDM/Ly), log in

5. Keybindings (SUPER = Windows key):
   - SUPER+Q: Terminal (kitty)
   - SUPER+D: App launcher (rofi)
   - SUPER+E: File manager (dolphin)
   - SUPER+F: Fullscreen
   - SUPER+L: Lock (hyprlock)
   - SUPER+SHIFT+W: Live wallpaper picker
   - SUPER+SHIFT+S: Screenshot region
   - SUPER+T: Wallpaper theme switcher
   - SUPER+SHIFT+T: Static wallpaper picker
   - SUPER+R: Restart waybar
   - SUPER+SHIFT+R: Waybar theme switcher
   - SUPER+1..0: Switch workspace
   - SUPER+SHIFT+1..0: Move window to workspace
   - SUPER+S: Special workspace (magic)
   - SUPER+V: Toggle float
   - SUPER+Mouse: Drag/Resize windows

6. Live wallpaper usage:
   ~/.config/live-wallpapers/livewallpaperctl set /path/to/video.mp4
   Or use SUPER+SHIFT+W for visual picker

7. Waybar themes: SUPER+SHIFT+R to switch between ~/.config/waybar* profiles

Backups of previous configs (if any): ~/.local/state/rice-backups/
EOF
}

main "$@"
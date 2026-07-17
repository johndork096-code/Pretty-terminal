#!/usr/bin/env bash
#
# Movie Hacker Terminal — installer for Raspberry Pi OS Lite (64-bit)
#
# Run this from the SAME folder as the other files it copies:
#   starship.toml, fastfetch-config.jsonc, tmux.conf, bashrc-block.sh
#
# Usage:
#   chmod +x install.sh
#   ./install.sh
#
set -euo pipefail

echo "=============================================="
echo " Movie Hacker Terminal — installer"
echo "=============================================="

if [ "$(uname -m)" != "aarch64" ]; then
    echo "WARNING: this script expects 64-bit Raspberry Pi OS (aarch64)."
    echo "Detected: $(uname -m). Some binary downloads may fail."
fi

# ------------------------------------------------------------------
# 1. Back up anything we are about to touch, so it's easy to undo.
# ------------------------------------------------------------------
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_DIR="$HOME/.terminal-setup-backup-$TIMESTAMP"
mkdir -p "$BACKUP_DIR/.config/fastfetch"

echo "==> Backing up existing configs to $BACKUP_DIR"
[ -f ~/.bashrc ]                          && cp ~/.bashrc "$BACKUP_DIR/.bashrc"
[ -f ~/.tmux.conf ]                       && cp ~/.tmux.conf "$BACKUP_DIR/.tmux.conf"
[ -f ~/.config/starship.toml ]            && cp ~/.config/starship.toml "$BACKUP_DIR/.config/starship.toml"
[ -f ~/.config/fastfetch/config.jsonc ]   && cp ~/.config/fastfetch/config.jsonc "$BACKUP_DIR/.config/fastfetch/config.jsonc"

echo "$BACKUP_DIR" > ~/.terminal-setup-last-backup

# ------------------------------------------------------------------
# 2. Packages available directly via apt (fast, no compiling).
# ------------------------------------------------------------------
echo "==> Installing apt packages (git, tmux, btop, bat, fd-find, ripgrep, fzf)..."
sudo apt update
sudo apt install -y \
    git tmux btop bat fd-find ripgrep fzf \
    libraspberrypi-bin curl gpg ca-certificates

# Debian ships 'bat' as 'batcat' and 'fd-find' as 'fdfind' to avoid name
# clashes with unrelated packages. We symlink the expected names.
mkdir -p ~/.local/bin
ln -sf "$(command -v batcat)" ~/.local/bin/bat
ln -sf "$(command -v fdfind)" ~/.local/bin/fd

# ------------------------------------------------------------------
# 3. eza (modern ls) — not in Debian's default repo, use its own apt repo.
# ------------------------------------------------------------------
echo "==> Installing eza..."
sudo mkdir -p /etc/apt/keyrings
wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc \
    | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg
echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" \
    | sudo tee /etc/apt/sources.list.d/gierens.list > /dev/null
sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
sudo apt update
sudo apt install -y eza

# ------------------------------------------------------------------
# 4. fastfetch — grab the latest arm64 .deb straight from GitHub releases.
# ------------------------------------------------------------------
echo "==> Installing fastfetch (latest arm64 release)..."
FASTFETCH_URL=$(curl -s https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest \
    | grep "browser_download_url.*aarch64.*\.deb\"" \
    | cut -d '"' -f 4 | head -n1)

if [ -z "$FASTFETCH_URL" ]; then
    echo "Could not auto-detect the fastfetch release URL."
    echo "Check https://github.com/fastfetch-cli/fastfetch/releases and install the *-aarch64.deb manually."
else
    wget -qO /tmp/fastfetch.deb "$FASTFETCH_URL"
    sudo apt install -y /tmp/fastfetch.deb
    rm -f /tmp/fastfetch.deb
fi

# ------------------------------------------------------------------
# 5. Starship prompt (official installer, single static binary).
# ------------------------------------------------------------------
echo "==> Installing Starship..."
curl -sS https://starship.rs/install.sh | sh -s -- -y

# ------------------------------------------------------------------
# 6. zoxide (smarter cd) — official installer, drops binary in ~/.local/bin.
# ------------------------------------------------------------------
echo "==> Installing zoxide..."
curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash

# ------------------------------------------------------------------
# 7. Deploy config files.
# ------------------------------------------------------------------
echo "==> Deploying config files..."
mkdir -p ~/.config/fastfetch
cp ./starship.toml ~/.config/starship.toml
cp ./fastfetch-config.jsonc ~/.config/fastfetch/config.jsonc
cp ./tmux.conf ~/.tmux.conf

# ------------------------------------------------------------------
# 8. Add the guarded block to .bashrc (only once).
# ------------------------------------------------------------------
echo "==> Wiring up ~/.bashrc..."
if ! grep -q "movie-hacker-terminal" ~/.bashrc 2>/dev/null; then
    cat ./bashrc-block.sh >> ~/.bashrc
    echo "    Added the movie-hacker-terminal block to ~/.bashrc"
else
    echo "    Block already present in ~/.bashrc — skipped (delete it manually first if you want to re-add)."
fi

echo
echo "=============================================="
echo " Done."
echo " Run:  source ~/.bashrc"
echo " or just reconnect your SSH session."
echo
echo " Backup of your previous configs: $BACKUP_DIR"
echo " To fully undo everything, see the README's 'Undo' section."
echo "=============================================="

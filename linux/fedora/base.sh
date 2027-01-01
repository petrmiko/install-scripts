#!/bin/bash

set -eu
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# DNF5 reads drop-ins first, so explicit settings in /etc/dnf/dnf.conf still win.
sudo install -Dm644 "$SCRIPT_DIR/dnf.conf" /etc/dnf/libdnf5.conf.d/99-petrmiko.conf
sudo dnf update -y --no-best

# build utils and dependencies
sudo dnf install -y @c-development openssl-devel \
    ncurses procps-ng curl file \
    glibc-langpack-cs git zsh

# console utils
sudo dnf install --skip-unavailable -y tig \
    eza \
    fd-find fzf ripgrep tmux zoxide \
    fastfetch \
    duf \
    btop htop \
    bat nano neovim micro jq \
    newt python3-newt \
    postgresql \
    tealdeer \
    zsh-syntax-highlighting

# enable RPM Fusion
sudo dnf install -y \
    https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
    https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

# Use the same Homebrew tools as Debian.
sh "$SCRIPT_DIR/../brew.sh"

bash "$SCRIPT_DIR/../../dotfiles.sh"

if ! /home/linuxbrew/.linuxbrew/bin/mise --cd "$HOME" install; then
    echo "Warning: mise tool setup failed; continuing Fedora installation" >&2
fi

# tmux plugins
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
    echo "Installing Tmux Plugin Manager"
    git clone https://github.com/tmux-plugins/tpm $HOME/.tmux/plugins/tpm
fi

# change shell
if [ ! "$SHELL" == "/usr/bin/zsh" ]; then
    echo "Changing shell to ZSH"
    chsh -s /usr/bin/zsh
fi

# Tailscale
if ! command -v tailscale --version 2>&1 >/dev/null; then
    if (whiptail --title "Tailscale" --yesno "Do you want to install Tailscale?\nAlert: needs to register device via browser!" --defaultno 8 78); then
        sudo dnf config-manager addrepo --overwrite --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
        sudo dnf install tailscale -y
        sudo systemctl enable --now tailscaled
        sudo tailscale up
    else
        echo "Tailscale not requested, skipping installation"
    fi
else
    echo "Tailscale is already installed"
fi

echo "Done - Base install is ready to use"

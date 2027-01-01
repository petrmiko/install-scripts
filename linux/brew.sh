#!/bin/bash
set -eu

if [ ! -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    echo "Installing brew"
    installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
    NONINTERACTIVE=1 /bin/bash -c "$installer"
fi

/home/linuxbrew/.linuxbrew/bin/brew install atuin chezmoi git-delta mise starship tpack

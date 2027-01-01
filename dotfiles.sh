#!/bin/bash

set -eu

# A fresh Linux install hasn't loaded Homebrew's shell environment yet.
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    export PATH="/home/linuxbrew/.linuxbrew/bin:$PATH"
fi

branch=${DOTFILES_BRANCH:-main}
# With .chezmoiroot, source-path points below the Git checkout.
working_tree=$(chezmoi execute-template '{{ .chezmoi.workingTree }}')
if [ -e "$working_tree/.git" ]; then
    current_branch=$(git -C "$working_tree" branch --show-current)
    if [ "$current_branch" != "$branch" ]; then
        echo "Expected branch '$branch' in $working_tree. Check the existing checkout before retrying." >&2
        exit 1
    fi
    chezmoi update --less-interactive
else
    # Prompt before replacing existing files, including shell profiles.
    chezmoi init --apply --less-interactive --branch "$branch" https://github.com/petrmiko/dotfiles.git
fi

# --keep-zshrc still creates a sample if the managed profile is missing.
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    if [ ! -f "$HOME/.zshrc" ]; then
        echo "No .zshrc after applying dotfiles. Check the checkout before installing Oh My Zsh." >&2
        exit 1
    fi
    echo "Installing Oh My Zsh"
    installer=$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)
    sh -c "$installer" "" --unattended --keep-zshrc
fi

#!/bin/bash

set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if ! command -v brew >/dev/null 2>&1; then
    if [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
        echo "Installing brew"
        installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
        /bin/bash -c "$installer"
    fi
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fi

brew bundle install --file="$SCRIPT_DIR/Brewfile"
bash "$SCRIPT_DIR/../dotfiles.sh"

echo "Done. Open a new terminal to see the changes."

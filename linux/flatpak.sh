#!/bin/bash

set -eu

install_music_assistant() (
    arch=$1
    case "$arch" in
        x86_64|aarch64) ;;
        *) echo "Skipping Music Assistant: no Flatpak bundle for $arch" >&2; return 0 ;;
    esac

    releases=https://github.com/music-assistant/desktop-app/releases
    release_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "$releases/latest")
    version=${release_url#"$releases/tag/"}
    case "$version" in
        ''|*[!a-zA-Z0-9._-]*) echo "Could not determine the latest Music Assistant release" >&2; return 1 ;;
    esac

    installed=$(flatpak list --system --app --columns=application,version |
        awk '$1 == "io.music_assistant.Companion" { print $2 }')
    if [ "$installed" = "${version#v}" ]; then
        return 0
    fi

    bundle_dir=$(mktemp -d)
    trap 'rm -rf -- "$bundle_dir"' EXIT
    bundle="$bundle_dir/Music.Assistant_${version#v}_${arch}.flatpak"
    curl -fsSL "$releases/download/$version/${bundle##*/}" -o "$bundle"
    # Flatpak's system helper does not authorize local bundle installs for normal users.
    sudo flatpak install --system -y --bundle "$bundle"
)

case "${1:-}" in
    --gnome|--kde) ;;
    *) echo "Usage: sh flatpak.sh [--gnome|--kde]" >&2; exit 1 ;;
esac

if ! { [ -t 0 ] && [ -t 2 ]; }; then
    echo "Skipping Flatpaks: the app checklist requires a terminal" >&2
    exit 0
fi
arch=$(flatpak --default-arch)
script_dir=$(dirname "$(readlink -f "$0")")
selected_apps=$(/usr/bin/python3 "$script_dir/flatpak-choices.py" "$1" "$arch" 3>&1 1>&2)
set --
install_music=no
for app in $selected_apps; do
    case "$app" in
        io.music_assistant.Companion) install_music=yes; continue ;;
    esac
    set -- "$@" "$app"
done
if [ "$#" -eq 0 ] && [ "$install_music" = no ]; then
    exit 0
fi

flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
if [ "$#" -gt 0 ]; then
    flatpak install -y --or-update flathub "$@"
fi
if [ "$install_music" = yes ]; then
    install_music_assistant "$arch"
fi

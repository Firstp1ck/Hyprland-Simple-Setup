#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=dotfiles/.config/hypr/scripts/app_log.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/app_log.sh"
hss_start_app_log wallpaper-picker

(($#)) || set -- toggle
image="$HOME/.local/share/hyprland-simple-setup/appimages/wallpaper.AppImage"
if [[ ! -x $image ]]; then
    message="Quickshell Wallpaper is not installed. Rerun setup to retry or select Waypaper."
    printf '%s\n' "$message" >&2
    [[ $1 == start ]] || notify-send -u critical "Wallpaper Picker" "$message" || true
    exit 127
fi

# Setup may copy wallpapers to ~/Bilder/Wallpapers, outside the picker defaults.
config_home=${XDG_CONFIG_HOME:-$HOME/.config}
prefs="$config_home/quickshell-wallpaper/prefs.json"
wallpaper_config="$HOME/.config/hypr/sources_specific/change_wallpaper.lua"
if [[ -z ${QUICKSHELL_WALLPAPER_DIR:-} && -r $wallpaper_config ]] &&
    ! jq -e '.folder | strings | length > 0' "$prefs" >/dev/null 2>&1; then
    wallpaper_dir=$(sed -nE 's/^[[:space:]]*wallpaper_dir[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$wallpaper_config" | head -n1)
    wallpaper_dir="${wallpaper_dir/\$HOME/$HOME}"
    if [[ -d $wallpaper_dir ]]; then
        export QUICKSHELL_WALLPAPER_DIR="$wallpaper_dir"
    fi
fi

runtime_args=()
if [[ ! -r /dev/fuse || ! -w /dev/fuse ]]; then
    runtime_args+=(--appimage-extract-and-run)
fi

exec "$image" "${runtime_args[@]}" "$@"

#!/usr/bin/env bash
set -euo pipefail

app=${1:?Pass keybindings, music, or calendar}
shift
case "$app" in
    keybindings|music|calendar) ;;
    *) printf 'Unknown Quickshell app: %s\n' "$app" >&2; exit 2 ;;
esac

image="$HOME/.local/share/hyprland-simple-setup/appimages/$app.AppImage"
config_home=${XDG_CONFIG_HOME:-$HOME/.config}
runtime_args=()
if [[ ! -r /dev/fuse || ! -w /dev/fuse ]]; then
    runtime_args+=(--appimage-extract-and-run)
fi

case "$app" in
    keybindings)
        if [[ ! -x $image || ! -f "$config_home/hypr/hyprland.lua" ]]; then
            exec "$HOME/.config/waybar/scripts/keybinds.py"
        fi
        if [[ ! -f "$config_home/quickshell/keybindings-editor/launch.py" ]]; then
            zenity --question --title='Set up Keybinding Editor' \
                --text='Install the editor? It will back up your Hyprland Lua configuration, attach its keybinding hooks and reload Hyprland.' \
                --ok-label=Install || exit 0
            if ! "$image" "${runtime_args[@]}" install; then
                notify-send 'Keybinding Editor setup failed' 'Check the Waybar log for details.'
                exit 1
            fi
        fi
        ;;
    calendar)
        if [[ ! -x $image && $# -eq 0 ]]; then
            exec "$HOME/.config/hypr/scripts/float_calendar.sh"
        fi
        ;;
esac

exec "$image" "${runtime_args[@]}" "$@"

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
        ;;
    music)
        if [[ $# -eq 1 && $1 == --bar ]]; then
            # Music emits a valid setup label with status 2, which Waybar hides.
            status=0
            "$image" "${runtime_args[@]}" "$@" || status=$?
            if [[ $status == 2 ]]; then
                exit 0
            fi
            exit "$status"
        fi
        if [[ $# -eq 0 || $1 == --setup ]]; then
            # The AppImage can fail to create a Wayland EGL context, even with acceleration.
            export QT_QUICK_BACKEND=${QT_QUICK_BACKEND:-software}
        fi
        ;;
    calendar)
        if [[ ! -x $image && $# -eq 0 ]]; then
            # The calendar role would lead straight back here when it names this app.
            roles_file=${HSS_ROLES_FILE:-$HOME/.config/hypr/roles.json}
            if [[ $(jq -r '.roles.calendar.package' "$roles_file") == quickshell-calendar ]]; then
                message="Quickshell Calendar is not installed. Rerun setup to retry, or select another calendar."
                printf '%s\n' "$message" >&2
                notify-send -u critical "Calendar" "$message" || true
                exit 127
            fi
            exec "$HOME/.config/hypr/scripts/float_calendar.sh"
        fi
        ;;
esac

exec "$image" "${runtime_args[@]}" "$@"

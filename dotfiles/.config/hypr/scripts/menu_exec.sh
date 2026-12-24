#!/usr/bin/env bash
set -euo pipefail

roles_file=${HSS_ROLES_FILE:-$HOME/.config/hypr/roles.json}
mode=normal
case "${1:-}" in
  --dmenu) mode=dmenu; shift ;;
  --toggle) mode=toggle; shift ;;
  --start) mode=start; shift ;;
esac

# shellcheck source=dotfiles/.config/hypr/scripts/app_log.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/app_log.sh"
hss_start_app_log launcher
[[ -r "$roles_file" ]] || { printf 'Missing role data: %s\n' "$roles_file" >&2; exit 1; }
package=$(jq -er '.roles.launcher.package' "$roles_file")
if [[ $package == bemenu ]]; then
  export BEMENU_BACKEND=wayland
fi
process=$(jq -er '.roles.launcher.process' "$roles_file")

if [[ "$mode" == dmenu ]]; then
  executable=$(jq -er '.roles.launcher.dmenu_executable' "$roles_file")
  mapfile -t args < <(jq -r '.roles.launcher.dmenu_args[]?' "$roles_file")
else
  executable=$(jq -er '.roles.launcher.executable' "$roles_file")
  mapfile -t args < <(jq -r '.roles.launcher.args[]?' "$roles_file")
fi

if [[ "$mode" == start ]]; then
  # Only Quickshell Launcher stays resident; the others start on demand.
  [[ $package == quickshell-launcher && -x $executable ]] || exit 0
  "$executable" start
  # Rebuild the file index once the login is over, so it does not slow the desktop down.
  sleep 70
  exec "$executable" refresh-data
fi

if [[ $package == quickshell-launcher && "$mode" != dmenu ]]; then
  # The resident process must survive a toggle, so it closes its own window.
  [[ "$mode" == normal ]] || args=(toggle)
  if "$executable" "${args[@]}" "$@"; then
    exit 0
  fi
  printf 'Quickshell Launcher did not open; using Wofi instead\n' >&2
  process=wofi
  executable=wofi
  args=(--show drun --style "$HOME/.config/wofi/menu.css")
  set --
fi

if [[ "$mode" == toggle ]]; then
  if pkill -u "$UID" -x -- "$process"; then
    exit 0
  else
    status=$?
  fi
  # No matching process means open the menu; other errors must remain visible.
  ((status == 1)) || exit "$status"
fi

exec "$executable" "${args[@]}" "$@"

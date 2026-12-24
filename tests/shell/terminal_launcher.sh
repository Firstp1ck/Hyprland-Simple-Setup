#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
set_role_defaults
list="$XDG_CONFIG_HOME/xdg-terminals.list"

expect_list() {
  local expected
  expected=$(printf '%s\n' "$@")
  [[ $(<"$list") == "$expected" ]] || {
    printf 'not ok - unexpected terminal list:\n%s\n' "$(<"$list")" >&2
    exit 1
  }
}

DRY_RUN=true "$repo_root/setup.sh" --test-scenario roles >"$fixture/out" 2>&1
[[ ! -e $list ]] || { printf 'not ok - dry run wrote the terminal list\n' >&2; exit 1; }

printf 'custom.desktop\nfoot.desktop\n' > "$list"
"$repo_root/setup.sh" --test-scenario roles >"$fixture/out" 2>&1
expect_list kitty.desktop custom.desktop foot.desktop
[[ ! -e $XDG_CONFIG_HOME/hyprland-xdg-terminals.list ]] || { printf 'not ok - created a list for Hyprland alone\n' >&2; exit 1; }
ROLE_TERMINAL=foot "$repo_root/setup.sh" --test-scenario roles >"$fixture/out" 2>&1
expect_list foot.desktop kitty.desktop custom.desktop

# xdg-terminal-exec prefers a list for the running desktop.
printf 'org.kde.konsole.desktop\n' > "$XDG_CONFIG_HOME/hyprland-xdg-terminals.list"
"$repo_root/setup.sh" --test-scenario roles >"$fixture/out" 2>&1
list="$XDG_CONFIG_HOME/hyprland-xdg-terminals.list" expect_list kitty.desktop org.kde.konsole.desktop

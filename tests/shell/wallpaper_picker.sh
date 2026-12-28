#!/usr/bin/env bash
# Hyprland resolves variables in the fixture's Hyprlang config.
# shellcheck disable=SC2016
set -euo pipefail

# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
set_role_defaults
unset ROLE_WALLPAPER_PICKER
roles="$HOME/.config/hypr/roles.json"
printf '{"schema_version":2,"roles":{},"selected":{}}\n' > "$roles"

for root in "$HOME/.config/hypr/sources" "$HOME/.config/hypr/sources_example"; do
    sed -i '/Open Wallpaper Picker/c\bind(main_mod .. " + CTRL + W", "Open Waypaper", hl.dsp.exec_cmd("waypaper"))' "$root/keybindings.lua"
    sed -i '/Open Wallpaper Picker/c\bindd = $mainMod $mainMod1, W, Open Waypaper - Wallpaper Manager, exec, waypaper' "$root/keybindings.conf"
    sed -i '/change_wallpaper[.]sh/c\    hl.exec_cmd("sleep 1; " .. apps.hyprscripts .. "/change_wallpaper.sh")' "$root/autostart.lua"
    sed -i '/change_wallpaper[.]sh/c\exec-once = $hyprscripts/change_wallpaper.sh \&' "$root/autostart.conf"
done

SELECTED_AUR_PACKAGES=waypaper-git "$repo_root/setup.sh" --test-scenario roles >/dev/null
HSS_RELIABILITY_ACTION=autostart-extras "$repo_root/setup.sh" --test-scenario reliability >/dev/null
jq -e '.roles.wallpaper_picker.package == "quickshell-wallpaper"' "$roles" >/dev/null
grep -E 'pacman -T .*python-pillow' "$STUB_LOG" >/dev/null
if grep -E 'pacman -T .*(waypaper-git|quickshell-wallpaper)' "$STUB_LOG"; then
    exit 1
fi
if output=$(ROLE_WALLPAPER_PICKER=quickshell-wallpaper \
    ROLE_WALLPAPER_PICKER_PACKAGES='quickshell-wallpaper waypaper-git' \
    "$repo_root/setup.sh" --test-scenario roles 2>&1); then
    printf 'not ok - setup accepted two wallpaper pickers\n' >&2
    exit 1
fi
grep -Fq 'ROLE_WALLPAPER_PICKER_PACKAGES accepts at most one package' <<< "$output"

for root in "$HOME/.config/hypr/sources" "$HOME/.config/hypr/sources_example"; do
    grep -Fq '%q wallpaper_picker", apps.hyprscripts .. "/role_exec.sh"' "$root/keybindings.lua"
    grep -Fq '"$hyprscripts/role_exec.sh" wallpaper_picker' "$root/keybindings.conf"
    grep -Fq '%q --startup", apps.hyprscripts .. "/change_wallpaper.sh"' "$root/autostart.lua"
    grep -Fq '"$hyprscripts/change_wallpaper.sh" --startup' "$root/autostart.conf"
done

wallpapers="$HOME/Bilder/Wallpapers"
apps="$HOME/.local/share/hyprland-simple-setup/appimages"
mkdir -p "$wallpapers" "$apps" "$fixture/bin" "$XDG_CONFIG_HOME/quickshell-wallpaper"
printf 'fixture\n' > "$wallpapers/fixture.png"
printf 'return {\n    wallpaper_dir = "%s",\n    monitors = {},\n}\n' "$wallpapers" > "$HOME/.config/hypr/sources_specific/change_wallpaper.lua"
export WALLPAPER_CHANGE_STAMP="$fixture/wallpaper-ready"
export PATH="$fixture/bin:$PATH"
cat > "$apps/wallpaper.AppImage" <<'APP'
#!/usr/bin/env bash
if [[ ${1:-} == --appimage-extract-and-run ]]; then shift; fi
if [[ $1 == start && ! -f $WALLPAPER_CHANGE_STAMP ]]; then exit 1; fi
printf '%s %s\n' "$*" "${QUICKSHELL_WALLPAPER_DIR:-unset}"
APP
cat > "$fixture/bin/waypaper" <<'WAYPAPER'
#!/usr/bin/env bash
printf 'waypaper %s\n' "$#"
WAYPAPER
cat > "$fixture/bin/hyprctl" <<'HYPRCTL'
#!/usr/bin/env bash
if [[ $1 == monitors ]]; then
    printf 'Monitor eDP-1 (ID 0):\n'
    exit 0
fi
[[ $1 == hyprpaper && $2 == wallpaper && $# == 3 ]]
HYPRCTL
printf '#!/bin/sh\nexit 0\n' > "$fixture/bin/pgrep"
chmod +x "$apps/wallpaper.AppImage" "$fixture/bin/"*

picker="$HOME/.config/hypr/scripts/role_exec.sh"
random="$HOME/.config/hypr/scripts/change_wallpaper.sh"
[[ $(env -u QUICKSHELL_WALLPAPER_DIR "$picker" wallpaper_picker) == "toggle $wallpapers" ]]
startup_output=$(env -u HYPRLAND_INSTANCE_SIGNATURE -u QUICKSHELL_WALLPAPER_DIR "$random" --startup)
grep -Fxq "start $wallpapers" <<< "$startup_output"
printf '{"folder":"/saved/user/wallpapers"}\n' > "$XDG_CONFIG_HOME/quickshell-wallpaper/prefs.json"
[[ $(env -u QUICKSHELL_WALLPAPER_DIR "$picker" wallpaper_picker) == "toggle unset" ]]

: > "$STUB_LOG"
ROLE_WALLPAPER_PICKER=waypaper-git "$repo_root/setup.sh" --test-scenario roles >/dev/null
grep -E 'pacman -T .*waypaper-git' "$STUB_LOG" >/dev/null
"$repo_root/setup.sh" --test-scenario roles >/dev/null
jq -e '
    .roles.wallpaper_picker.package == "waypaper-git"
    and ([.selected.wallpaper_picker[].package] == ["waypaper-git"])
' "$roles" >/dev/null
[[ $("$picker" wallpaper_picker) == 'waypaper 0' ]]
[[ -z $("$picker" wallpaper_picker start) ]]
ROLE_WALLPAPER_PICKER=quickshell-wallpaper "$repo_root/setup.sh" --test-scenario roles >/dev/null
jq -e '.roles.wallpaper_picker.package == "quickshell-wallpaper"' "$roles" >/dev/null
printf 'ok - wallpaper picker defaults, upgrades, hotkeys, startup, and saved Waypaper choice\n'

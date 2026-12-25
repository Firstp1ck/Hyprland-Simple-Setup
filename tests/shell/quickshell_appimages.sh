#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
set_role_defaults

(
    # shellcheck source=setup.sh
    source "$repo_root/setup.sh"
    hss_init_run 'Quickshell AppImage fixture'
    app_dir="$HOME/.local/share/hyprland-simple-setup/appimages"
    config="$HOME/.config/waybar/config.jsonc"

    curl() {
        local url=${!#} repo
        printf '%s\n' "$url" >> "$fixture/requests"
        case "$url" in
            https://api.github.com/repos/Firstp1ck/*/releases/latest)
                repo=${url%/releases/latest}
                cat -- "$fixture/${repo##*/}.json"
                ;;
            https://github.com/Firstp1ck/*/releases/download/*/*-x86_64.AppImage)
                while [[ $# -gt 1 && $1 != --output ]]; do shift; done
                printf '%s\n' "$url" >> "$fixture/downloads"
                if [[ $url == */quickshell-launcher/* ]]; then
                    cp -- "$fixture/launcher-asset" "$2"
                else
                    cp -- "$fixture/asset" "$2"
                fi
                ;;
            *) return 22 ;;
        esac
    }

    release_fixture() {
        local repo=$1 tag=$2 digest=$3 filename="$1-$2-x86_64.AppImage"
        jq -n --arg tag "$tag" --arg name "$filename" --arg digest "$digest" \
            --arg url "https://github.com/Firstp1ck/$repo/releases/download/$tag/$filename" '
            {tag_name: $tag, assets: [
                {name: "ignored-aarch64.AppImage", state: "uploaded"},
                {name: ($name + ".sha256"), state: "uploaded"},
                {name: $name, state: "uploaded", browser_download_url: $url, digest: $digest}
            ]}
        ' > "$fixture/$repo.json"
    }

    uname() { printf '%s\n' x86_64; }
    ROLE_BAR=ironbar
    install_quickshell_appimages
    [[ ! -e $fixture/requests ]]
    ROLE_BAR=waybar

    DRY_RUN=true
    install_quickshell_appimages
    [[ ${#DRY_RUN_OPERATIONS[@]} == 3 && ! -e $app_dir && ! -e $fixture/requests ]]
    DRY_RUN=false

    printf '#!/bin/sh\nprintf "%%s\\n" "$@"\n' > "$fixture/asset"
    digest=$(hss_sha256 "$fixture/asset")
    for repo in hyprland-keybindings quickshell-music quickshell-calendar; do
        release_fixture "$repo" fixture-v1 "sha256:$digest"
    done
    install_quickshell_appimages
    for app in calendar music keybindings; do
        [[ -x $app_dir/$app.AppImage ]]
        cmp "$fixture/asset" "$app_dir/$app.AppImage"
    done
    install_quickshell_appimages
    [[ $(wc -l < "$fixture/downloads") == 3 ]]
    [[ $(grep -c '/releases/latest$' "$fixture/requests") == 6 ]]

    printf '# changed in fixture-v2\n' >> "$fixture/asset"
    new_digest=$(hss_sha256 "$fixture/asset")
    release_fixture quickshell-music fixture-v2 "sha256:$new_digest"
    install_quickshell_appimages
    [[ $(wc -l < "$fixture/downloads") == 4 ]]
    grep -q '/fixture-v2/' "$fixture/downloads"
    cmp "$fixture/asset" "$app_dir/music.AppImage"

    release_fixture quickshell-music fixture-v3 ""
    ! install_quickshell_appimage music quickshell-music || exit 1
    [[ $(wc -l < "$fixture/downloads") == 4 ]]
    release_fixture quickshell-music fixture-v3 "sha256:$digest"
    ! install_quickshell_appimage music quickshell-music || exit 1
    [[ $(hss_sha256 "$app_dir/music.AppImage") == "$new_digest" ]]

    update_waybar_role_config "$config"
    jq -e '
        .["modules-center"] == ["custom/music"]
        and (.["modules-right"] | index("custom/calendar") != null and index("clock") == null)
        and (.["custom/music"].exec | endswith(" music --bar"))
        and (.["custom/calendar"].exec | endswith(" calendar --waybar"))
        and (.["custom/calendar"]["on-click-right"] | contains("float_calendar.sh"))
        and (.["custom/menu"]["menu-actions"].keybinds | endswith(" keybindings"))
    ' "$config" >/dev/null
    config_digest=$(hss_sha256 "$config")
    update_waybar_role_config "$config"
    [[ $(hss_sha256 "$config") == "$config_digest" ]]

    cat > "$config" <<'JSONC'
{
  "modules-center": [/* keep my layout */ "custom/music"],
  "modules-right": ["custom/calendar"],
  "custom/music": {"exec": "my-music-status"},
  "custom/calendar": {"exec": "my-calendar-status"},
}
JSONC
    config_digest=$(hss_sha256 "$config")
    update_waybar_role_config "$config"
    [[ $(hss_sha256 "$config") == "$config_digest" ]]

    launcher="$HOME/.config/waybar/scripts/quickshell_app.sh"
    [[ $("$launcher" music --volume-step -5 | tail -n 2) == $'--volume-step\n-5' ]]
    [[ $("$launcher" calendar --waybar | tail -n 1) == --waybar ]]

    mkdir -p "$fixture/bin"
    printf '#!/bin/sh\nexit 1\n' > "$fixture/bin/zenity"
    chmod +x "$fixture/bin/zenity"
    cat > "$app_dir/keybindings.AppImage" <<'KEYBINDINGS'
#!/usr/bin/env bash
if [[ ${1:-} == --appimage-extract-and-run ]]; then shift; fi
[[ $# == 0 ]] || exit 1
printf 'AppImage opened its first-launch flow\n'
KEYBINDINGS
    test ! -e "$HOME/.config/quickshell/keybindings-editor/launch.py"
    output=$(PATH="$fixture/bin:$PATH" "$launcher" keybindings)
    [[ $output == 'AppImage opened its first-launch flow' ]]

    cat > "$app_dir/music.AppImage" <<'MUSIC'
#!/usr/bin/env bash
if [[ ${1:-} == --appimage-extract-and-run ]]; then shift; fi
case "${1:-}" in
    --bar)
        printf '%s\n' "${MUSIC_BAR_LINE:?}"
        exit "${MUSIC_BAR_EXIT:?}"
        ;;
    *)
        printf '%s\n' "${QT_QUICK_BACKEND-unset}"
        ;;
esac
MUSIC
    setup_line='{"text":"Music setup required","tooltip":"Open Quickshell Music to finish setup"}'
    status_line='{"text":"Playing"}'
    output=$(MUSIC_BAR_LINE="$setup_line" MUSIC_BAR_EXIT=2 "$launcher" music --bar)
    [[ $output == "$setup_line" ]]
    output=$(MUSIC_BAR_LINE="$status_line" MUSIC_BAR_EXIT=0 "$launcher" music --bar)
    [[ $output == "$status_line" ]]
    status=0
    MUSIC_BAR_LINE="$status_line" MUSIC_BAR_EXIT=1 "$launcher" music --bar >/dev/null || status=$?
    [[ $status == 1 ]]
    [[ $(env -u QT_QUICK_BACKEND "$launcher" music) == software ]]
    [[ $(QT_QUICK_BACKEND=rhi "$launcher" music) == rhi ]]
    [[ $(env -u QT_QUICK_BACKEND "$launcher" music --control toggle) == unset ]]

    rm -- "$app_dir/calendar.AppImage"
    cat > "$fixture/bin/notify-send" <<'NOTIFY'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$NOTIFY_LOG"
NOTIFY
    chmod +x "$fixture/bin/notify-send"
    roles_file="$fixture/calendar-roles.json"
    printf '{"roles":{"calendar":{"package":"quickshell-calendar"}}}\n' > "$roles_file"
    status=0
    PATH="$fixture/bin:$PATH" HSS_ROLES_FILE="$roles_file" NOTIFY_LOG="$fixture/notification" \
        timeout 10 "$launcher" calendar 2>/dev/null || status=$?
    [[ $status == 127 ]]
    grep -q 'Rerun setup' "$fixture/notification"

    # The calendar and launcher roles install their apps without Waybar.
    ROLE_BAR=ironbar
    ROLE_CALENDAR=quickshell-calendar
    ROLE_LAUNCHER=quickshell-launcher
    : > "$fixture/requests"
    DRY_RUN=true
    DRY_RUN_OPERATIONS=()
    install_quickshell_appimages
    [[ ${#DRY_RUN_OPERATIONS[@]} == 3 && ! -s $fixture/requests && ! -e $app_dir/launcher.AppImage ]]
    DRY_RUN=false

    write_launcher_asset() {
        local version=$1
        cat > "$fixture/launcher-asset" <<LAUNCHER
#!/usr/bin/env bash
if [[ \${1:-} == --appimage-extract-and-run ]]; then shift; fi
case "\${1:-}" in
    --version) printf '%s\n' "$version" ;;
    --install)
        printf '%s\n' "$version" >> "$fixture/installs"
        [[ ! -e $fixture/fail-install ]] || exit 1
        mkdir -p "\$HOME/.local/bin"
        printf '#!/bin/sh\necho %s\n' "$version" > "\$HOME/.local/bin/quickshell-launcher"
        chmod +x "\$HOME/.local/bin/quickshell-launcher"
        ;;
    *) exit 2 ;;
esac
LAUNCHER
        release_fixture quickshell-launcher "v$version" "sha256:$(hss_sha256 "$fixture/launcher-asset")"
    }
    write_launcher_asset 1
    release_fixture quickshell-calendar fixture-v1 "sha256:$(hss_sha256 "$fixture/asset")"
    install_quickshell_appimages
    [[ -x $app_dir/calendar.AppImage && -x $app_dir/launcher.AppImage ]]
    [[ $("$HOME/.local/bin/quickshell-launcher") == 1 ]]
    ! grep -Eq 'hyprland-keybindings|quickshell-music' "$fixture/requests" || exit 1
    install_quickshell_appimages
    [[ $(wc -l < "$fixture/installs") == 1 ]]

    # A failed installation leaves a verified download behind, so the next run must finish it.
    write_launcher_asset 2
    touch "$fixture/fail-install"
    install_quickshell_appimages
    [[ $("$HOME/.local/bin/quickshell-launcher") == 1 ]]
    rm -- "$fixture/fail-install"
    install_quickshell_appimages
    [[ $("$HOME/.local/bin/quickshell-launcher") == 2 ]]

    ! grep -q 'quickshell-wallpaper' "$fixture/requests" || exit 1
    ROLE_BAR=ironbar ROLE_CALENDAR=merkuro ROLE_LAUNCHER=wofi
    ROLE_WALLPAPER_PICKER=quickshell-wallpaper
    release_fixture quickshell-wallpaper v0.1.0 "sha256:$(hss_sha256 "$fixture/asset")"
    uname() { printf '%s\n' aarch64; }
    install_quickshell_appimages
    [[ ! -e $app_dir/wallpaper.AppImage ]]
    ! grep -q 'quickshell-wallpaper' "$fixture/requests" || exit 1
    uname() { printf '%s\n' x86_64; }
    install_quickshell_appimages
    [[ -x $app_dir/wallpaper.AppImage ]]
    cmp "$fixture/asset" "$app_dir/wallpaper.AppImage"
    hss_on_exit 0 || exit 1
)

printf 'ok - setup installs verified Quickshell apps for the selected roles, reuses them, and retries failures\n'

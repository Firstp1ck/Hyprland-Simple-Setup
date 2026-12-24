#!/usr/bin/env bash

install_waybar_appimage() {
    local app=$1 repo=$2 destination metadata asset url digest download installed_digest
    destination="$HOME/.local/share/hyprland-simple-setup/appimages/$app.AppImage"
    if is_dry_run; then
        write_file_atomic "$destination" /dev/null "Install verified $app AppImage from GitHub"
        return
    fi

    metadata=$(curl --disable --fail --silent --show-error --location \
        --proto '=https' --proto-redir '=https' --connect-timeout 10 --max-time 20 \
        --retry 2 --retry-max-time 45 --header 'Accept: application/vnd.github+json' \
        "https://api.github.com/repos/Firstp1ck/$repo/releases/latest") || return 1
    if ! asset=$(jq -er --arg prefix "https://github.com/Firstp1ck/$repo/releases/download/" '
        .assets
        | map(select(.state == "uploaded" and (.name | endswith("-x86_64.AppImage"))))
        | select(length == 1) | .[0]
        | select(.browser_download_url | strings | startswith($prefix))
        | select(.digest | strings | test("^sha256:[a-f0-9]{64}$"))
        | [.browser_download_url, (.digest | ltrimstr("sha256:"))]
        | @tsv
    ' <<<"$metadata"); then
        print_error "Latest $app release must provide one x86-64 AppImage with a SHA-256 digest"
        return 1
    fi
    IFS=$'\t' read -r url digest <<<"$asset"

    if [[ -f $destination && -x $destination ]]; then
        installed_digest=$(hss_sha256 "$destination") || return 1
        if [[ $installed_digest == "$digest" ]]; then
            print_message "Using the installed $app AppImage"
            return 0
        fi
    fi

    print_message "Downloading the $app AppImage"
    make_tmp download appimage.XXXXXX || return 1
    if ! curl --disable --fail --silent --show-error --location \
        --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 300 \
        --retry 2 --retry-max-time 600 --output "$download" "$url"; then
        return 1
    fi
    if [[ $(hss_sha256 "$download") != "$digest" ]]; then
        print_error "Checksum mismatch for the $app AppImage"
        return 1
    fi
    write_file_atomic "$destination" "$download" "Install verified $app AppImage" 0755
}

install_waybar_appimages() {
    [[ $ROLE_BAR == waybar ]] || return 0
    if [[ $(uname -m) != x86_64 ]]; then
        record_skipped install_waybar_appimages "Quickshell AppImages are available for x86-64 only"
        return 0
    fi

    local app repo
    while read -r app repo; do
        if ! install_waybar_appimage "$app" "$repo"; then
            print_warning "Could not install the $app AppImage. Rerun setup to retry."
            record_warning install_waybar_appimages "Could not install the $app AppImage"
        fi
    done <<'REPOSITORIES'
keybindings hyprland-keybindings
music quickshell-music
calendar quickshell-calendar
REPOSITORIES
}

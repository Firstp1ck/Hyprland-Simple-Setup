#!/usr/bin/env bash

install_waybar_appimage() {
    local app=$1 release=$2 digest=$3 destination download installed_digest
    destination="$HOME/.local/share/hyprland-simple-setup/appimages/$app.AppImage"
    if is_dry_run; then
        write_file_atomic "$destination" /dev/null "Install verified $app AppImage from GitHub"
        return
    fi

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
        --retry 2 --retry-max-time 600 --output "$download" "https://github.com/Firstp1ck/$release"; then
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

    local app release digest
    # Pin the release assets and their published SHA-256 checksums together.
    while read -r app release digest; do
        if ! install_waybar_appimage "$app" "$release" "$digest"; then
            print_warning "Could not install the $app AppImage. Rerun setup to retry."
            record_warning install_waybar_appimages "Could not install the $app AppImage"
        fi
    done <<'ASSETS'
keybindings hyprland-keybindings/releases/download/v0.4.0/hyprland-keybindings-0.4.0-x86_64.AppImage b761f78068ab4922d092a9ea3a40d01f4b1586318ab529809d9624047d91d9fa
music quickshell-music/releases/download/v0.1.0/Quickshell_Music-0.1.0-x86_64.AppImage 894ebdbf7c4cf6abfeb9d6f828b381d6d57212bfe932b7daa943158e3a724249
calendar quickshell-calendar/releases/download/v0.1.0/Quickshell_Calendar-0.1.0-x86_64.AppImage d997a4b9be942cb24b61a35bba41a4bd344db64ed7a8ea9fb0bae015930a622b
ASSETS
}

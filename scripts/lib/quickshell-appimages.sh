#!/usr/bin/env bash

install_quickshell_appimage() {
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

# The launcher stays resident, so it runs from an unpacked copy instead of a mounted AppImage.
install_quickshell_launcher_command() {
    local image="$HOME/.local/share/hyprland-simple-setup/appimages/launcher.AppImage"
    local command="$HOME/.local/bin/quickshell-launcher" version
    local -a runtime_args=()
    if is_dry_run; then
        log_dry_run_operation install_quickshell_launcher_command "Would run $image --install to create $command"
        return 0
    fi
    if [[ ! -r /dev/fuse || ! -w /dev/fuse ]]; then
        runtime_args+=(--appimage-extract-and-run)
    fi

    version=$(timeout 60 "$image" "${runtime_args[@]}" --version </dev/null) || return 1
    if [[ -x $command && $(timeout 60 "$command" --version </dev/null 2>/dev/null) == "$version" ]]; then
        return 0
    fi
    print_message "Installing the launcher command"
    timeout --kill-after=10 300 "$image" "${runtime_args[@]}" --install </dev/null || return 1
    [[ -x $command ]]
}

install_quickshell_app() {
    local app=$1 repo=$2
    install_quickshell_appimage "$app" "$repo" || return 1
    [[ $app != launcher ]] || install_quickshell_launcher_command
}

install_quickshell_appimages() {
    local app
    local -a apps=()
    local -A repos=(
        [keybindings]=hyprland-keybindings
        [music]=quickshell-music
        [calendar]=quickshell-calendar
        [launcher]=quickshell-launcher
        [wallpaper]=quickshell-wallpaper
    )
    [[ $ROLE_BAR != waybar ]] || apps+=(keybindings music calendar)
    [[ $ROLE_CALENDAR != quickshell-calendar ]] || append_unique apps calendar
    [[ $ROLE_LAUNCHER != quickshell-launcher ]] || apps+=(launcher)
    [[ $ROLE_WALLPAPER_PICKER != quickshell-wallpaper ]] || apps+=(wallpaper)
    ((${#apps[@]})) || return 0
    if [[ $(uname -m) != x86_64 ]]; then
        record_skipped install_quickshell_appimages "Quickshell AppImages are available for x86-64 only"
        return 0
    fi

    for app in "${apps[@]}"; do
        if ! install_quickshell_app "$app" "${repos[$app]}"; then
            print_warning "Could not install the $app AppImage. Rerun setup to retry."
            record_warning install_quickshell_appimages "Could not install the $app AppImage"
        fi
    done
}

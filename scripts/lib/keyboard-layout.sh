#!/usr/bin/env bash

# Keyboard layout detection and configuration for setup.sh. This file is sourced.
#
# A layout is written as "layout" or "layout:variant" with the XKB names Hyprland
# uses, for example "us" or "ch:de_nodeadkeys". Pairs keep their commas: "us,ru".
# "keep" leaves an existing input configuration alone.

KEYBOARD_LAYOUT=""
KEYBOARD_LAYOUT_DEFAULT=""
KEYBOARD_LAYOUT_SOURCE=""
KEYBOARD_LAYOUT_FALLBACK=us

# Reads or edits the effective kb_layout and kb_variant in a Hyprland input file.
# Settings inside device blocks belong to one keyboard and are ignored.
# shellcheck disable=SC2016 # awk program
KEYBOARD_CONFIG_AWK='
function assigns(line, key) { return line ~ ("^[ \t]*" key "[ \t]*=") }
function literal(line, key) {
    if (lua) return line ~ ("^[ \t]*" key "[ \t]*=[ \t]*(\"[^\"]*\"|\047[^\047]*\047)[ \t]*[,;]?[ \t]*(--.*)?$")
    return line ~ ("^[ \t]*" key "[ \t]*=[ \t]*[A-Za-z0-9_,:.-]*[ \t]*(#.*)?$")
}
function split_line(line,   quote) {
    match(line, /^[^=]*=[ \t]*/)
    head = substr(line, 1, RLENGTH)
    tail = substr(line, RLENGTH + 1)
    if (lua) {
        quote = substr(tail, 1, 1)
        tail = substr(tail, 2)
        value = substr(tail, 1, index(tail, quote) - 1)
        tail = substr(tail, index(tail, quote) + 1)
    } else {
        value = tail
        sub(/[ \t]*(#.*)?$/, "", value)
        tail = substr(tail, length(value) + 1)
        sub(/=$/, "= ", head)
    }
}
function with_value(line, new, followed) {
    split_line(line)
    # The last field of a Lua table needs no separator until another one follows.
    if (lua && followed && tail !~ /^[ \t]*[,;]/) tail = "," tail
    return lua ? head "\"" new "\"" tail : head new tail
}
function setting(key, new,   indent) {
    match(lines[at["kb_layout"]], /^[ \t]*/)
    indent = substr(lines[at["kb_layout"]], 1, RLENGTH)
    return indent key " = " (lua ? "\"" new "\"," : new)
}
BEGIN { split("kb_layout kb_variant kb_options", keys, " ") }
{
    lines[NR] = $0
    if (lua ? /hl\.device[ \t]*\(/ : /^[ \t]*device[^={]*\{/) device = 1
    if (!device) for (i in keys) if (assigns($0, keys[i])) at[keys[i]] = NR
    if (device && (lua ? /\}[ \t]*\)/ : /\}/)) device = 0
}
END {
    for (i in keys) known[keys[i]] = (keys[i] in at) && literal(lines[at[keys[i]]], keys[i])
    editable = known["kb_layout"] && (known["kb_variant"] || !("kb_variant" in at))
    if (mode == "read") {
        if (!editable) exit 1
        split_line(lines[at["kb_layout"]]); result = value
        if (known["kb_variant"]) {
            split_line(lines[at["kb_variant"]])
            if (value != "") result = result ":" value
        }
        print result
        exit 0
    }
    if (editable) {
        added = ""
        if (known["kb_variant"]) lines[at["kb_variant"]] = with_value(lines[at["kb_variant"]], variant)
        else added = added "\n" setting("kb_variant", variant)
        # Without a switch key, only the first of several layouts can be used.
        if (layout ~ /,/) {
            if (known["kb_options"]) {
                split_line(lines[at["kb_options"]])
                if (value !~ /(^|,)grp:/)
                    lines[at["kb_options"]] = with_value(lines[at["kb_options"]], (value == "" ? "" : value ",") "grp:shifts_toggle")
            } else if (!("kb_options" in at)) added = added "\n" setting("kb_options", "grp:shifts_toggle")
        }
        lines[at["kb_layout"]] = with_value(lines[at["kb_layout"]], layout, added != "") added
    }
    for (n = 1; n <= NR; n++) print lines[n]
    if (editable) exit 0
    # The last assignment wins, so a computed value can stay where it is.
    if (lua) printf "\n-- Keyboard layout chosen in setup.\nhl.config({\n    input = {\n        kb_layout = \"%s\",\n        kb_variant = \"%s\",\n    },\n})\n", layout, variant
    else printf "\n# Keyboard layout chosen in setup.\ninput {\n    kb_layout = %s\n    kb_variant = %s\n}\n", layout, variant
}
'

keyboard_layout_valid() {
    local layout=${1%%:*} variant=""
    [[ $1 == *:* ]] && variant=${1#*:}
    [[ $1 =~ ^[A-Za-z0-9_]+(,[A-Za-z0-9_]+)*(:[A-Za-z0-9_,-]*)?$ ]] || return 1
    # xkbcli uses the same library as Hyprland. A plain console install may not have it yet.
    command -v xkbcli >/dev/null 2>&1 || return 0
    timeout 5 xkbcli compile-keymap --layout "$layout" --variant "$variant" >/dev/null 2>&1
}

# Hyprland 0.55 and newer load input.lua. Older dotfiles have only input.conf.
keyboard_config_file() {
    local name
    for name in input.lua input.conf; do
        if [[ -f $1/$name ]]; then
            printf '%s\n' "$1/$name"
            return 0
        fi
    done
    return 1
}

keyboard_config_awk() {
    local extension=$1 lua=0
    shift
    [[ $extension == lua ]] && lua=1
    awk -v lua="$lua" "$@" "$KEYBOARD_CONFIG_AWK"
}

read_keyboard_config() {
    keyboard_config_awk "${1##*.}" -v mode=read < "$1"
}

hyprland_keyboard_layout() {
    local layout variant
    [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && command -v hyprctl >/dev/null 2>&1 || return 0
    layout=$(timeout 5 hyprctl getoption input:kb_layout 2>/dev/null | sed -n 's/^[[:space:]]*str:[[:space:]]*//p')
    variant=$(timeout 5 hyprctl getoption input:kb_variant 2>/dev/null | sed -n 's/^[[:space:]]*str:[[:space:]]*//p')
    printf '%s\n' "$layout${variant:+:$variant}"
}

# Console keymaps have their own names: "uk" is the XKB layout "gb".
xkb_layout_for_keymap() {
    local map=/usr/share/systemd/kbd-model-map
    case "$1" in
        # Common keymaps missing from systemd's table.
        de_CH-latin1) echo ch ;;
        colemak) echo us:colemak ;;
        dvorak-programmer) echo us:dvp ;;
        fr-bepo) echo fr:bepo ;;
        neo) echo de:neo ;;
        ca|cz|pl) echo "$1" ;;
        *)
            [[ -r $map ]] || return 0
            awk -v keymap="$1" '$1 == keymap { print $2 ($4 == "-" ? "" : ":" $4); exit }' "$map"
            ;;
    esac
}

# Prints an "X11 <name>" value from localectl. Missing values appear as "(unset)" or "n/a".
x11_keyboard_setting() {
    sed -n "s/^ *X11 $2: *//p" <<< "$1" | grep -vxE '\(unset\)|n/a'
}

system_keyboard_layout() {
    local status layout variant keymap
    status=$(LC_ALL=C timeout 5 localectl status 2>/dev/null)
    layout=$(x11_keyboard_setting "$status" Layout)
    variant=$(x11_keyboard_setting "$status" Variant)
    keymap=$(sed -n 's/^ *VC Keymap: *//p' <<< "$status")
    if [[ -z $status ]]; then
        keymap=$(sed -n 's/^KEYMAP=//p' "$(setup_etc_root)/vconsole.conf" 2>/dev/null | tail -n 1 | tr -d "\"'")
    fi
    if [[ -n $layout ]]; then
        layout+="${variant:+:$variant}"
    else
        layout=$(xkb_layout_for_keymap "$keymap")
    fi
    # systemd lists non-Latin layouts as "ru,us". Hyprland matches shortcuts against
    # the first layout, so Super+Q would not work there. Variants move along.
    if [[ $layout =~ ^([a-z]+),us(:([^,]*),?([^,]*))?$ && ${BASH_REMATCH[1]} != cz ]]; then
        layout="us,${BASH_REMATCH[1]}"
        [[ -z ${BASH_REMATCH[3]}${BASH_REMATCH[4]} ]] || layout+=":${BASH_REMATCH[4]},${BASH_REMATCH[3]}"
    fi
    if [[ -n $layout ]] && ! keyboard_layout_valid "$layout"; then
        layout=${layout%%:*}
        keyboard_layout_valid "$layout" || layout=""
    fi
    printf '%s\n' "$layout"
}

# Sets KEYBOARD_LAYOUT_DEFAULT and KEYBOARD_LAYOUT_SOURCE.
detect_keyboard_layout() {
    local dir file running system
    for dir in "$HOME/.config/hypr/sources" "$HOME/dotfiles/.config/hypr/sources"; do
        file=$(keyboard_config_file "$dir") || continue
        KEYBOARD_LAYOUT_DEFAULT=$(read_keyboard_config "$file") || KEYBOARD_LAYOUT_DEFAULT=keep
        KEYBOARD_LAYOUT_SOURCE="your ${file##*/}"
        return 0
    done
    running=$(hyprland_keyboard_layout)
    system=$(system_keyboard_layout)
    # Hyprland's generated configuration always says "us", even when the system was
    # installed with another keyboard. Only then does the system setting win.
    if [[ -n $running && ( $running != us || -z $system ) ]]; then
        KEYBOARD_LAYOUT_DEFAULT=$running
        KEYBOARD_LAYOUT_SOURCE="running Hyprland"
    elif [[ -n $system ]]; then
        KEYBOARD_LAYOUT_DEFAULT=$system
        KEYBOARD_LAYOUT_SOURCE="system settings"
    else
        KEYBOARD_LAYOUT_DEFAULT=$KEYBOARD_LAYOUT_FALLBACK
        KEYBOARD_LAYOUT_SOURCE="fallback, none detected"
    fi
}

# Prints "<layout><TAB><source>" for the TUI. Fails when the override is unknown.
show_keyboard_layout() {
    local override=${KEYBOARD_LAYOUT_OVERRIDE//[[:space:]]/}
    if [[ -n $override ]]; then
        [[ $override == keep ]] || keyboard_layout_valid "$override" || {
            printf 'Unknown keyboard layout: %s\n' "$override" >&2
            return 1
        }
        printf '%s\tchosen\n' "${override%:}"
        return 0
    fi
    detect_keyboard_layout
    printf '%s\t%s\n' "$KEYBOARD_LAYOUT_DEFAULT" "$KEYBOARD_LAYOUT_SOURCE"
}

get_keyboard_layout_choice() {
    local choice
    [[ -z $KEYBOARD_LAYOUT ]] || return 0
    detect_keyboard_layout
    if [[ ${NON_INTERACTIVE:-false} == true ]]; then
        choice=${KEYBOARD_LAYOUT_OVERRIDE//[[:space:]]/}
        if [[ -n $choice && $choice != keep ]] && ! keyboard_layout_valid "$choice"; then
            print_warning "Unknown KEYBOARD_LAYOUT_OVERRIDE '$choice'. Using $KEYBOARD_LAYOUT_DEFAULT."
            record_warning "get_keyboard_layout_choice" "Unknown keyboard layout '$choice'; used $KEYBOARD_LAYOUT_DEFAULT"
            choice=""
        fi
    else
        echo "Keyboard layout as layout or layout:variant, for example us, gb or ch:fr."
        while true; do
            choice=""
            # End of input accepts the default.
            read -rp "Press Enter for $KEYBOARD_LAYOUT_DEFAULT ($KEYBOARD_LAYOUT_SOURCE): " choice || break
            choice=${choice//[[:space:]]/}
            [[ -z $choice || $choice == keep ]] && break
            keyboard_layout_valid "$choice" && break
            print_warning "Unknown keyboard layout: $choice"
        done
    fi
    KEYBOARD_LAYOUT=${choice:-$KEYBOARD_LAYOUT_DEFAULT}
    KEYBOARD_LAYOUT=${KEYBOARD_LAYOUT%:}
    [[ -z $choice ]] || KEYBOARD_LAYOUT_SOURCE=chosen
    print_message "Keyboard layout: $KEYBOARD_LAYOUT ($KEYBOARD_LAYOUT_SOURCE)"
}

# Nothing may follow a final return statement in a Lua module.
lua_accepts_more_statements() {
    if command -v luac >/dev/null 2>&1; then
        { cat -- "$1"; printf '\ndo end\n'; } | luac -p - 2>/dev/null
    else
        # Hyprland brings luac. Without it, better skip a file than break it.
        ! grep -qw return "$1"
    fi
}

# Writes the chosen layout to the input file Hyprland loads. An unchanged choice
# leaves the file untouched.
set_keyboard_layout_config() {
    local source_dir="$HOME/dotfiles/.config/hypr/sources" dir file source_file="" found=false variant fallback
    [[ $KEYBOARD_LAYOUT != keep ]] || return 0
    for dir in "$source_dir" "$HOME/.config/hypr/sources"; do
        file=$(keyboard_config_file "$dir") || continue
        found=true
        # A Stow link already sees the source update.
        [[ -n $source_file && $file -ef $source_file ]] && continue
        [[ $dir == "$source_dir" ]] && source_file=$file
        [[ $(read_keyboard_config "$file") != "$KEYBOARD_LAYOUT" ]] || continue
        # The packages may only now provide xkbcli, so an early choice is checked again.
        if ! keyboard_layout_valid "$KEYBOARD_LAYOUT"; then
            fallback=$KEYBOARD_LAYOUT_DEFAULT
            [[ $fallback == keep ]] || keyboard_layout_valid "$fallback" || fallback=$KEYBOARD_LAYOUT_FALLBACK
            print_warning "Unknown keyboard layout '$KEYBOARD_LAYOUT'. Using $fallback."
            record_warning "set_keyboard_layout_config" "Unknown keyboard layout '$KEYBOARD_LAYOUT'; used $fallback"
            KEYBOARD_LAYOUT=$fallback
            [[ $KEYBOARD_LAYOUT != keep && $(read_keyboard_config "$file") != "$KEYBOARD_LAYOUT" ]] || continue
        fi
        if [[ $file == *.lua ]] && ! read_keyboard_config "$file" >/dev/null && ! lua_accepts_more_statements "$file"; then
            print_warning "Set kb_layout to $KEYBOARD_LAYOUT yourself in $file."
            record_warning "set_keyboard_layout_config" "Keyboard layout could not be set in $file"
            continue
        fi
        variant=""
        [[ $KEYBOARD_LAYOUT == *:* ]] && variant=${KEYBOARD_LAYOUT#*:}
        edit_file_atomic "$file" "keyboard layout $KEYBOARD_LAYOUT" \
            keyboard_config_awk "${file##*.}" -v mode=write -v layout="${KEYBOARD_LAYOUT%%:*}" -v variant="$variant" || return 1
        print_message "Keyboard layout set to $KEYBOARD_LAYOUT in $file"
    done
    if is_dry_run; then
        [[ $found == true ]] || log_dry_run_operation "set_keyboard_layout_config" "Would set keyboard layout $KEYBOARD_LAYOUT"
    elif [[ $found == false ]]; then
        print_warning "No Hyprland input configuration found. Keyboard layout was not set."
        record_warning "set_keyboard_layout_config" "No Hyprland input configuration found"
    fi
}

# The login screen reads the system's X11 keyboard setting instead of Hyprland's.
set_login_keyboard_layout() {
    local layout=${KEYBOARD_LAYOUT%%:*} variant="" status model options new_options command
    [[ -n $KEYBOARD_LAYOUT && $KEYBOARD_LAYOUT != keep ]] || return 0
    command -v sddm >/dev/null 2>&1 || return 0
    [[ $KEYBOARD_LAYOUT == *:* ]] && variant=${KEYBOARD_LAYOUT#*:}
    if ! status=$(LC_ALL=C timeout 5 localectl status 2>/dev/null); then
        print_warning "localectl is not available. The login screen keeps its keyboard layout."
        record_warning "set_login_keyboard_layout" "The login screen keyboard layout was not set"
        return 0
    fi
    model=$(x11_keyboard_setting "$status" Model)
    options=$(x11_keyboard_setting "$status" Options)
    new_options=$options
    # Like in Hyprland, several layouts need a switch key.
    if [[ $layout == *,* && ! $options =~ (^|,)grp: ]]; then
        new_options="${options:+$options,}grp:shifts_toggle"
    fi
    [[ $(x11_keyboard_setting "$status" Layout) != "$layout" \
        || $(x11_keyboard_setting "$status" Variant) != "$variant" || $new_options != "$options" ]] || return 0
    # Keep the console keymap: it may be the one a disk password is typed with at boot.
    printf -v command 'sudo localectl --no-convert set-x11-keymap %q %q %q %q' "$layout" "$model" "$variant" "$new_options"
    if execute_command "$command" "Set the login screen keyboard layout to $KEYBOARD_LAYOUT"; then
        is_dry_run || print_message "Login screen keyboard layout set to $KEYBOARD_LAYOUT"
    fi
}

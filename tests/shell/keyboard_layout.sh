#!/usr/bin/env bash
# ShellCheck 0.9, used by CI, takes variables set in setup.sh for this file's own.
# shellcheck disable=SC2031
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
set_role_defaults
unset KEYBOARD_LAYOUT_OVERRIDE HYPRLAND_INSTANCE_SIGNATURE

sources="$HOME/dotfiles/.config/hypr/sources"
input="$sources/input.lua"
stubs="$fixture/bin"
export HSS_TEST_ETC_ROOT="$fixture/etc"
mkdir -p "$stubs" "$HSS_TEST_ETC_ROOT"
export PATH="$stubs:$PATH"

# Stand-ins for the machine setup.sh runs on.
cat > "$stubs/localectl" <<'STUB'
#!/usr/bin/env bash
[[ -n ${STUB_LOCALE:-} ]] || exit 1
printf 'System Locale: LANG=C.UTF-8\n%b\n' "$STUB_LOCALE"
STUB
cat > "$stubs/hyprctl" <<'STUB'
#!/usr/bin/env bash
case "$2" in
  input:kb_layout) printf 'str: %s\nset: true\n' "$STUB_HYPR_LAYOUT" ;;
  input:kb_variant) printf 'str: %s\nset: true\n' "${STUB_HYPR_VARIANT:-}" ;;
esac
STUB
cat > "$stubs/xkbcli" <<'STUB'
#!/usr/bin/env bash
case "$3:$5" in
  us:|gb:|de:|de:nodeadkeys|ch:de_nodeadkeys|ch:fr|us,ru:|us,ru:,phonetic|cz,us:|fr:) exit 0 ;;
esac
exit 1
STUB
chmod +x "$stubs"/*

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

expect_layout() {
  local name=$1 expected=$2 actual
  actual=$("$repo_root/setup.sh" --show-keyboard-layout) || fail "$name: detection failed"
  [[ $actual == "$expected" ]] || fail "$name: expected '$expected', got '$actual'"
}

# setup.sh does not run with errexit or nounset.
choose_and_write() (
  set +eu
  # shellcheck source=setup.sh
  source "$repo_root/setup.sh"
  hss_begin_run "keyboard layout" && get_keyboard_layout_choice && set_keyboard_layout_config
)

run_setup() {
  choose_and_write > "$fixture/output" 2>&1 || fail "setup failed: $(tail -n 5 "$fixture/output")"
}

check_lua() {
  command -v luac >/dev/null 2>&1 || return 0
  luac -p "$input" || fail "$1: invalid Lua written"
}

expect_line() {
  grep -Fxq -- "$2" "$1" || fail "missing '$2' in $1"
}

### Detection without an existing input configuration
mv "$sources" "$fixture/sources"

STUB_LOCALE='    VC Keymap: sg\n   X11 Layout: ch\n  X11 Variant: de_nodeadkeys' \
  expect_layout "system layout with variant" $'ch:de_nodeadkeys\tsystem settings'
STUB_LOCALE='    VC Keymap: (unset)\n   X11 Layout: (unset)' \
  expect_layout "nothing configured" $'us\tfallback, none detected'
expect_layout "no localectl" $'us\tfallback, none detected'

if [[ -r /usr/share/systemd/kbd-model-map ]]; then
  STUB_LOCALE='    VC Keymap: uk\n   X11 Layout: (unset)' \
    expect_layout "console keymap uk" $'gb\tsystem settings'
  STUB_LOCALE='    VC Keymap: de-latin1-nodeadkeys\n   X11 Layout: n/a' \
    expect_layout "console keymap with variant" $'de:nodeadkeys\tsystem settings'
  STUB_LOCALE='    VC Keymap: ru\n   X11 Layout: (unset)' \
    expect_layout "non-Latin pair" $'us,ru\tsystem settings'
  printf 'KEYMAP="de-latin1"\nFONT=x\n' > "$HSS_TEST_ETC_ROOT/vconsole.conf"
  expect_layout "vconsole.conf without localectl" $'de\tsystem settings'
  rm -- "$HSS_TEST_ETC_ROOT/vconsole.conf"
fi
STUB_LOCALE='    VC Keymap: not-a-keymap\n   X11 Layout: (unset)' \
  expect_layout "unknown console keymap" $'us\tfallback, none detected'

STUB_LOCALE='   X11 Layout: ru,us\n   X11 Variant: phonetic,' \
  expect_layout "non-Latin pair with variant" $'us,ru:,phonetic\tsystem settings'

export HYPRLAND_INSTANCE_SIGNATURE=test
STUB_HYPR_LAYOUT=ch STUB_HYPR_VARIANT=fr STUB_LOCALE='   X11 Layout: de' \
  expect_layout "running Hyprland" $'ch:fr\trunning Hyprland'
STUB_HYPR_LAYOUT=us STUB_LOCALE='   X11 Layout: de' \
  expect_layout "generated Hyprland default" $'de\tsystem settings'
STUB_HYPR_LAYOUT=us expect_layout "Hyprland default only" $'us\trunning Hyprland'
unset HYPRLAND_INSTANCE_SIGNATURE

KEYBOARD_LAYOUT_OVERRIDE=' ch:fr ' expect_layout "override" $'ch:fr\tchosen'
if KEYBOARD_LAYOUT_OVERRIDE=german "$repo_root/setup.sh" --show-keyboard-layout > "$fixture/output" 2>&1; then
  fail "unknown override accepted"
fi
grep -Fq 'Unknown keyboard layout: german' "$fixture/output" || fail "unknown override not named"
printf 'ok - the current layout is detected\n'

### Writing
mv "$fixture/sources" "$sources"

before=$(<"$input")
STUB_LOCALE='   X11 Layout: de' run_setup
[[ $(<"$input") == "$before" ]] || fail "second run changed input.lua"
KEYBOARD_LAYOUT_OVERRIDE=german run_setup
[[ $(<"$input") == "$before" ]] || fail "unknown layout changed input.lua"
grep -Fq "Unknown KEYBOARD_LAYOUT_OVERRIDE 'german'" "$fixture/output" || fail "no warning for unknown layout"
DRY_RUN=true KEYBOARD_LAYOUT_OVERRIDE=ch:fr run_setup
[[ $(<"$input") == "$before" ]] || fail "dry run changed input.lua"
printf 'ok - an existing input.lua stays unchanged without a valid choice\n'

KEYBOARD_LAYOUT_OVERRIDE=ch:de_nodeadkeys "$repo_root/setup.sh" --test-scenario roles > "$fixture/output" 2>&1 \
  || fail "role scenario failed: $(tail -n 5 "$fixture/output")"
expect_line "$input" '        kb_layout = "ch",'
expect_line "$input" '        kb_variant = "de_nodeadkeys",'
[[ $(diff <(printf '%s\n' "$before") "$input" | grep -c '^>') == 2 ]] || fail "other input settings changed"
KEYBOARD_LAYOUT_OVERRIDE=us,ru run_setup
expect_line "$input" '        kb_layout = "us,ru",'
expect_line "$input" '        kb_variant = "",'
expect_line "$input" '        kb_options = "numpad:pc,grp:shifts_toggle",'
printf 'ok - a choice changes only the layout, and pairs get a switch key\n'

# Without a variant line, with a comment and a separate layout for one keyboard.
cat > "$input" <<'LUA'
hl.config({
    input = {
        kb_layout = 'gb', -- at home
    },
})
hl.device({
    name = "other",
    kb_layout = "us",
})
LUA
before=$(<"$input")
run_setup
[[ $(<"$input") == "$before" ]] || fail "custom input.lua changed"
KEYBOARD_LAYOUT_OVERRIDE=ch:fr run_setup
expect_line "$input" '        kb_layout = "ch", -- at home'
expect_line "$input" '        kb_variant = "fr",'
expect_line "$input" '    kb_layout = "us",'

# A computed value cannot be read, so it is kept unless the user chooses a layout.
printf 'local mine = "gb"\nhl.config({ input = {\n    kb_layout = mine,\n} })\n' > "$input"
before=$(<"$input")
run_setup
[[ $(<"$input") == "$before" ]] || fail "computed layout changed"
KEYBOARD_LAYOUT_OVERRIDE=de run_setup
expect_line "$input" '    kb_layout = mine,'
[[ $("$repo_root/setup.sh" --show-keyboard-layout) == $'de\tyour input.lua' ]] || fail "appended layout not effective"
KEYBOARD_LAYOUT_OVERRIDE=gb run_setup
[[ $(grep -c 'Keyboard layout chosen' "$input") == 1 ]] || fail "second choice appended another block"
check_lua "computed layout"

# The last field of a table may have no comma.
for last_line in 'kb_layout = "gb"' 'kb_layout = "gb" -- at home' 'kb_layout = "gb";'; do
  printf 'hl.config({ input = {\n    %s\n} })\n' "$last_line" > "$input"
  KEYBOARD_LAYOUT_OVERRIDE=us,ru run_setup
  grep -Eq '^    kb_layout = "us,ru"[,;]' "$input" || fail "no separator after: $last_line"
  expect_line "$input" '    kb_options = "grp:shifts_toggle",'
  check_lua "$last_line"
done

for module in 'return { kb_layout = mine }' $'local input = {\n    kb_layout = mine,\n}\n  return input'; do
  printf '%s\n' "$module" > "$input"
  KEYBOARD_LAYOUT_OVERRIDE=de run_setup
  [[ $(<"$input") == "$module" ]] || fail "text added after return"
  grep -Fq 'Set kb_layout to de yourself' "$fixture/output" || fail "no hint about the unchanged module"
done

# Without luac, a file with any return statement stays as it is.
mkdir "$fixture/no-luac"
ln -s -t "$fixture/no-luac" /usr/bin/*
rm -f -- "$fixture/no-luac"/luac*
printf 'local kb_layout = mine\n  ; return kb_layout\n' > "$input"
PATH="$stubs:$fixture/no-luac" KEYBOARD_LAYOUT_OVERRIDE=de run_setup
[[ $(<"$input") == $'local kb_layout = mine\n  ; return kb_layout' ]] || fail "text added after return without luac"

if command -v luac >/dev/null 2>&1; then
  printf 'local function mine()\n    return "gb"\nend\nhl.config({ input = {\n    kb_layout = mine(),\n} })\n' > "$input"
  KEYBOARD_LAYOUT_OVERRIDE=de run_setup
  [[ $("$repo_root/setup.sh" --show-keyboard-layout) == $'de\tyour input.lua' ]] || fail "return inside a function blocked the choice"
  check_lua "return inside a function"
fi
printf 'ok - custom input.lua files keep their own settings\n'

# Dotfiles from before the Lua configuration.
rm -- "$input"
KEYBOARD_LAYOUT_OVERRIDE=ch:fr run_setup
expect_line "$sources/input.conf" '    kb_layout = ch # Set your preferred keyboard layout'
expect_line "$sources/input.conf" '    kb_variant = fr'
[[ ! -e $input ]] || fail "input.lua created next to an older configuration"
printf 'ok - older input.conf files are updated\n'

### Prompt
output=$(printf '1\nnope\nch:fr\n' | NON_INTERACTIVE=false KEYBOARD_LAYOUT_OVERRIDE='' "$repo_root/setup.sh" --test-scenario roles 2>&1)
grep -Fq 'Unknown keyboard layout: nope' <<< "$output" || fail "prompt accepted an unknown layout"
grep -Fq 'Keyboard layout: ch:fr (chosen)' <<< "$output" || fail "prompt choice not used"
printf 'ok - the prompt repeats after an unknown layout\n'

### Login screen
printf '#!/usr/bin/env bash\n' > "$stubs/sddm"
chmod +x "$stubs/sddm"
set_login() {
  : > "$STUB_LOG"
  (
    set +eu
    export NON_INTERACTIVE=true
    # shellcheck source=setup.sh
    source "$repo_root/setup.sh"
    # shellcheck disable=SC2034 # Read by set_login_keyboard_layout.
    KEYBOARD_LAYOUT=$1
    set_login_keyboard_layout
  ) > "$fixture/output" 2>&1 || fail "login layout failed: $(<"$fixture/output")"
}
expect_login_call() {
  [[ $(sed -n '/set-x11-keymap/s/^sudo -n /sudo /p' "$STUB_LOG") == "$2" ]] || fail "$1: $(<"$STUB_LOG")"
}
system_de='    VC Keymap: de\n   X11 Layout: de\n    X11 Model: pc105\n  X11 Options: caps:escape'

STUB_LOCALE=$system_de set_login ch:fr
expect_login_call "new layout" "sudo localectl --no-convert set-x11-keymap ch pc105 fr caps:escape"
STUB_LOCALE=$system_de set_login us,ru
expect_login_call "two layouts" "sudo localectl --no-convert set-x11-keymap us\\,ru pc105 '' caps:escape\\,grp:shifts_toggle"
STUB_LOCALE='   X11 Layout: (unset)' set_login us
expect_login_call "no system layout" "sudo localectl --no-convert set-x11-keymap us '' '' ''"
STUB_LOCALE=$system_de set_login de
expect_login_call "unchanged layout" ""
STUB_LOCALE=$system_de set_login keep
expect_login_call "keep" ""
STUB_LOCALE=$system_de DRY_RUN=true set_login us
expect_login_call "dry run" ""
grep -Fq 'login screen keyboard layout to us' "$fixture/output" || fail "dry run does not name the login screen"
set_login us
expect_login_call "no localectl" ""
grep -Fq 'login screen keeps its keyboard layout' "$fixture/output" || fail "missing localectl not explained"
printf 'ok - the login screen gets the chosen layout and the console keeps its own\n'

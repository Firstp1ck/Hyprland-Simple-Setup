#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"

theme="$fixture/theme"
mkdir -p "$fixture/bin" "$theme/Backgrounds"
# Like git-lfs: pull replaces the pointers only after a local install.
cat > "$fixture/bin/git" <<'STUB'
#!/usr/bin/env bash
if [[ $1 == clone ]]; then
  echo clone >> "$GIT_LOG"
  cp -r "$CLONE_SOURCE" "$3"
  exit
fi
[[ $1 == -C && $3 == lfs ]] || exit 2
echo "$4" >> "$GIT_LOG"
case "$4" in
  install) : > "$2/lfs-installed" ;;
  pull)
    [[ ${LFS_FAIL:-0} == 0 ]] || exit 1
    [[ ! -e $2/lfs-installed ]] || echo image > "$2/Backgrounds/a.jpg"
    ;;
esac
STUB
printf '#!/usr/bin/env bash\n' > "$fixture/bin/git-lfs"
chmod +x "$fixture/bin/git" "$fixture/bin/git-lfs"
export PATH="$fixture/bin:$PATH" GIT_LOG="$fixture/git.log"

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

reset_theme() {
  rm -f -- "$theme/lfs-installed" "$GIT_LOG"
  printf 'version https://git-lfs.github.com/spec/v1\n' > "$theme/Backgrounds/a.jpg"
}

# setup.sh does not run with errexit or nounset.
fetch() (
  set +eu
  # shellcheck source=setup.sh
  source "$repo_root/setup.sh"
  fetch_sddm_theme_images "$theme"
)

reset_theme
fetch >"$fixture/out" 2>&1 || fail "download failed: $(<"$fixture/out")"
[[ $(<"$theme/Backgrounds/a.jpg") == image ]] || fail "pointer not replaced"

rm -- "$GIT_LOG"
fetch >"$fixture/out" 2>&1 || fail "complete theme rejected"
[[ ! -e $GIT_LOG ]] || fail "complete theme downloaded again"

reset_theme
if LFS_FAIL=1 fetch >"$fixture/out" 2>&1; then
  fail "failed download reported success"
fi

reset_theme
DRY_RUN=true fetch >"$fixture/out" 2>&1 || fail "dry run failed"
[[ ! -e $GIT_LOG ]] || fail "dry run downloaded images"
printf 'ok - theme pictures are downloaded when needed\n'

### Hyprland wallpaper as the login background
reset_theme
printf '[General]\nBackground="Backgrounds/a.jpg"\n' > "$theme/theme.conf"
export CLONE_SOURCE="$theme" HSS_TEST_ETC_ROOT="$fixture/etc"
installed="$fixture/themes/eucalyptus-drop"
wallpaper="$fixture/hypr/wall0.png"
mkdir -p "$fixture/themes" "$fixture/hypr" "$HSS_TEST_ETC_ROOT/sddm.conf.d"
printf 'wallpaper\n' > "$wallpaper"
printf '#!/usr/bin/env bash\n' > "$fixture/bin/sddm"
chmod +x "$fixture/bin/sddm"
settings=$'[General]\nBackground="Backgrounds/wall0.png"'

configure() {
  rm -f -- "$GIT_LOG"
  (
    set +eu
    # shellcheck source=setup.sh
    source "$repo_root/setup.sh"
    # shellcheck disable=SC2034 # Read by configure_sddm_theme.
    SDDM_THEME_DIR=$installed HYPRLAND_WALLPAPER=$wallpaper
    write_text_atomic() { :; }
    # The real step also creates /etc/sddm.conf.d.
    execute_command() {
      case "$1" in
        *"/etc/sddm.conf.d"*) return 0 ;;
        *) is_dry_run || bash -c "$1" ;;
      esac
    }
    make_tmp() { printf -v "$1" '%s' "$fixture/tmp-file"; }
    configure_sddm_theme
  ) > "$fixture/out" 2>&1 || fail "theme step failed: $(<"$fixture/out")"
}

expect_wallpaper() {
  [[ $(<"$installed/theme.conf.user") == "$settings" ]] || fail "$1: background not selected"
  cmp -s "$wallpaper" "$installed/Backgrounds/wall0.png" || fail "$1: wallpaper not copied"
}

DRY_RUN=true configure
[[ ! -e $installed ]] || fail "dry run installed the theme"

configure
expect_wallpaper "new theme"
[[ $(<"$GIT_LOG") == clone ]] || fail "theme pictures downloaded although unused"
cmp -s "$theme/theme.conf" "$installed/theme.conf" || fail "theme.conf changed"

configure
expect_wallpaper "second run"
[[ ! -e $GIT_LOG ]] || fail "second run downloaded the theme again"

# An earlier setup installed the theme without the wallpaper, or stopped while copying it.
rm -- "$installed/theme.conf.user"
printf 'wall' > "$installed/Backgrounds/wall0.png"
configure
expect_wallpaper "existing theme"
printf 'ok - the Hyprland wallpaper becomes the login background\n'

printf '[General]\nBackground="mine.png"\n' > "$installed/theme.conf.user"
configure
[[ $(<"$installed/theme.conf.user") == *mine.png* ]] || fail "user settings replaced"
printf 'ok - existing login settings are kept\n'

rm -r -- "$installed" "$wallpaper"
configure
[[ ! -e $installed/theme.conf.user ]] || fail "missing wallpaper selected"
[[ $(<"$installed/Backgrounds/a.jpg") == image ]] || fail "theme's own pictures not downloaded"
printf 'ok - without the wallpaper the theme keeps its own background\n'

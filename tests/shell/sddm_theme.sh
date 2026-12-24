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

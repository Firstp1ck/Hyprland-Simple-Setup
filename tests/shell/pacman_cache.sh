#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"

export CACHE_ONE="$fixture/cache one" CACHE_TWO="$fixture/cache-two" DB_PATH="$fixture/db"
bin="$fixture/bin"
mkdir -p "$bin" "$DB_PATH"
cat > "$bin/pacman-conf" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  CacheDir) printf '%s/\n' "$CACHE_ONE" "$CACHE_TWO" "$CACHE_ONE-missing" ;;
  DBPath) printf '%s/\n' "$DB_PATH" ;;
esac
STUB
# Like pacman 7.1: report every download directory as an error, then succeed.
cat > "$bin/pacman" <<'STUB'
#!/usr/bin/env bash
[[ $1 == -Sc ]] || exit 0
for dir in "$CACHE_ONE"/download-* "$CACHE_TWO"/download-*; do
  [[ ! -d $dir ]] || echo "error: could not open file $dir: Error reading fd 7"
done
STUB
printf '#!/usr/bin/env bash\n' > "$bin/paccache"
chmod +x "$bin/pacman-conf" "$bin/pacman" "$bin/paccache"
export PATH="$bin:$PATH"

reset_cache() {
  rm -rf -- "$CACHE_ONE" "$CACHE_TWO"
  mkdir -p "$CACHE_ONE/download-empty" "$CACHE_ONE/other-empty" "$CACHE_TWO/download-empty"
  chmod 700 "$CACHE_ONE/download-empty"
  : > "$CACHE_ONE/kept.pkg.tar.zst"
}

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

# setup.sh does not run with errexit or nounset.
run_remove_cache() (
  set +eu
  # shellcheck source=setup.sh
  source "$repo_root/setup.sh"
  remove_cache
)

for distro in arch endeavouros other; do
  reset_cache
  output=$(DISTRO=$distro run_remove_cache 2>&1)
  [[ $output == *"Pacman cache removed."* ]] || fail "$distro: cache step did not finish: $output"
  [[ $output != *error:* ]] || fail "$distro: stale directories reported as errors: $output"
  [[ ! -e $CACHE_ONE/download-empty && ! -e $CACHE_TWO/download-empty ]] || fail "$distro: stale directory left"
  [[ -d $CACHE_ONE/other-empty && -f $CACHE_ONE/kept.pkg.tar.zst ]] || fail "$distro: unrelated cache content removed"
done

# A partial download stays, and pacman's message about it stays visible.
reset_cache
mkdir "$CACHE_ONE/download-partial"
: > "$CACHE_ONE/download-partial/file.part"
output=$(run_remove_cache 2>&1)
[[ -f $CACHE_ONE/download-partial/file.part ]] || fail "partial download removed"
[[ $output == *error:*download-partial* ]] || fail "real pacman error hidden: $output"

# Nothing is removed while another pacman holds the database lock.
reset_cache
: > "$DB_PATH/db.lck"
run_remove_cache >/dev/null 2>&1
[[ -d $CACHE_ONE/download-empty && -d $CACHE_TWO/download-empty ]] || fail "removed while pacman holds the lock"
rm -- "$DB_PATH/db.lck"

[[ ! -e $DB_PATH/db.lck ]] || fail "cleanup left pacman's lock behind"

# A pacman that starts during the cleanup finds the database locked.
# shellcheck disable=SC2016 # Expanded by the stub.
printf '#!/usr/bin/env bash\n[[ ! -e $DB_PATH/db.lck ]] || : > "$DB_PATH/was-locked"\nexec %q "$@"\n' "$(command -v find)" > "$bin/find"
chmod +x "$bin/find"
reset_cache
run_remove_cache >/dev/null 2>&1
[[ -e $DB_PATH/was-locked ]] || fail "cleanup runs without pacman's lock"
[[ ! -e $DB_PATH/db.lck ]] || fail "cleanup left pacman's lock behind"
rm -- "$bin/find"

reset_cache
DRY_RUN=true run_remove_cache >/dev/null 2>&1
[[ -d $CACHE_ONE/download-empty && -d $CACHE_TWO/download-empty ]] || fail "dry run removed directories"

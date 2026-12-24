#!/usr/bin/env bash
# ShellCheck 0.9, used by CI, takes variables set in setup.sh for this file's own.
# shellcheck disable=SC2031
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"

export HSS_TEST_ETC_ROOT="$fixture/etc" HSS_SYSTEMD_UNIT_DIR="$fixture/lib"
override="$HSS_TEST_ETC_ROOT/systemd/system/grub-btrfsd.service.d/override.conf"
mkdir -p "$HSS_SYSTEMD_UNIT_DIR" "${override%/*}"

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

# setup.sh does not run with errexit or nounset.
configure() (
  set +eu
  # shellcheck source=setup.sh
  source "$repo_root/setup.sh"
  hss_init_run 'grub-btrfsd fixture' || exit 1
  check_bootloader() { return 0; }
  mount() { echo '/dev/sda2 on / type btrfs (rw)'; }
  pacman() { [[ ${SNAPPER:-0} == 1 && $* == '-Qq cachyos-snapper-support' ]]; }
  # The step creates the live override directory, which this fixture replaces.
  sudo() { [[ $1 == mkdir ]] || command sudo "$@"; }
  export -f sudo
  configure_grub_btrfsd
)

assert_override() {
  local expected
  printf -v expected '[Service]\nExecStart=\nExecStart=%s' "$1"
  [[ $(<"$override") == "$expected" ]] || fail "$2: $(<"$override")"
}

if output=$(configure 2>&1); then
  fail "missing unit reported success"
fi
[[ $output == *"No ExecStart found"* ]] || fail "missing unit not explained: $output"
[[ ! -e $override ]] || fail "override written without an ExecStart"
if grep -q 'enable grub-btrfsd' "$STUB_LOG"; then
  fail "service enabled without an ExecStart"
fi

printf '[Service]\nExecStart=/usr/bin/grub-btrfsd --syslog /.snapshots\n' \
  > "$HSS_SYSTEMD_UNIT_DIR/grub-btrfsd.service"
configure >"$fixture/out" 2>&1 || fail "packaged unit: $(<"$fixture/out")"
assert_override '/usr/bin/grub-btrfsd --timeshift-auto --syslog /.snapshots' 'packaged unit'
grep -q 'enable grub-btrfsd' "$STUB_LOG" || fail "service not enabled"
grep -q 'restart grub-btrfsd' "$STUB_LOG" || fail "running service keeps the old command"

SNAPPER=1 configure >"$fixture/out" 2>&1 || fail "Snapper: $(<"$fixture/out")"
assert_override '/usr/bin/grub-btrfsd --syslog /.snapshots' 'Snapper keeps the packaged command'

printf '[Service]\nExecStart=/usr/bin/grub-btrfsd --verbose /custom\n' \
  > "$HSS_TEST_ETC_ROOT/systemd/system/grub-btrfsd.service"
configure >"$fixture/out" 2>&1 || fail "admin unit: $(<"$fixture/out")"
assert_override '/usr/bin/grub-btrfsd --timeshift-auto --verbose /custom' 'admin unit wins'

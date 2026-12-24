#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
unset XDG_CURRENT_DESKTOP DESKTOP_SESSION HYPRLAND_INSTANCE_SIGNATURE
mkdir -p "$fixture/bin"
# shellcheck disable=SC2016 # Expanded by the stub.
printf '#!/usr/bin/env bash\n[[ ${!#} == "${RUNNING:-none}" ]]\n' > "$fixture/bin/pgrep"
chmod +x "$fixture/bin/pgrep"
export PATH="$fixture/bin:$PATH"

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

# setup.sh does not run with errexit or nounset.
run() (
  set +eu
  # shellcheck source=setup.sh
  source "$repo_root/setup.sh"
  "$@"
  printf 'soft errors: %s\n' "${SUMMARY_SOFT_ERRORS[*]}"
)

output=$(run check_desktop_environment 2>&1)
[[ $output == *"Session: Unknown"* ]] || fail "no session: $output"
[[ $output != *failed* && $output == *"soft errors: " ]] || fail "probe reported as a failure: $output"
output=$(RUNNING=plasmashell run check_desktop_environment 2>&1)
[[ $output == *"Session: KDE"* ]] || fail "KDE not detected: $output"

output=$(run execute_command false 2>&1)
[[ $output == *"Command for 'false' failed."* ]] || fail "failure does not name the command: $output"

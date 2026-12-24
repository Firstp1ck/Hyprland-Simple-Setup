#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT

export HSS_BOOTSTRAP="$repo_root/install.sh"
export HSS_DIR="$fixture/checkout"
export HSS_REF=main
export PATH="$fixture/bin:$PATH"
mkdir -p -- "$HSS_DIR" "$fixture/bin"

cat > "$HSS_DIR/setup.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

case "$HSS_EXPECT_INPUT" in
  terminal)
    [[ -t 0 ]] || { printf 'Expected standard input to be a terminal.\n' >&2; exit 1; }
    ;;
  redirected)
    IFS= read -r answer
    [[ "$answer" == "redirected input" ]]
    ;;
  eof)
    [[ ! -t 0 ]]
    ! IFS= read -r answer
    ;;
esac
printf 'Input verified: %s (%s) via %s\n' "$HSS_EXPECT_INPUT" "${1:-no arguments}" "${0##*/}"
EOF

install -m 0755 "$HSS_DIR/setup.sh" "$fixture/bin/hyprland-simple-setup"
git -C "$HSS_DIR" init -q -b main
git -C "$HSS_DIR" add -- setup.sh
git -C "$HSS_DIR" -c user.name=Test -c user.email=test@example.invalid \
  -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm 'Add setup fixture'

# The fixture checks the terminal descriptor without simulating an installer prompt.
run_in_terminal() {
  local output
  if ! output=$(timeout 10s script -qec "$1" /dev/null </dev/null); then
    printf '%s\n' "$output" >&2
    return 1
  fi
  printf '%s\n' "$output"
}

export NON_INTERACTIVE=false
export HSS_EXPECT_INPUT=terminal
run_in_terminal "cat \"\$HSS_BOOTSTRAP\" | bash -s -- --no-update --no-tui -- test-option" |
  grep -F 'Input verified: terminal (test-option) via setup.sh'
HSS_REPO="file://$fixture/checkout" HSS_DIR="$fixture/fresh" run_in_terminal \
  "cat \"\$HSS_BOOTSTRAP\" | bash" |
  grep -F 'Input verified: terminal (no arguments) via hyprland-simple-setup'

HSS_EXPECT_INPUT=redirected run_in_terminal \
  "printf 'redirected input\n' | bash \"\$HSS_BOOTSTRAP\" --no-update --no-tui" |
  grep -F 'Input verified: redirected'

NON_INTERACTIVE=true HSS_EXPECT_INPUT=eof run_in_terminal \
  "cat \"\$HSS_BOOTSTRAP\" | bash -s -- --no-update --no-tui" |
  grep -F 'Input verified: eof'

HSS_EXPECT_INPUT=eof setsid --wait bash -c \
  "cat \"\$HSS_BOOTSTRAP\" | bash -s -- --no-update --no-tui" |
  grep -F 'Input verified: eof'

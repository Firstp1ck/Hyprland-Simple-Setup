#!/usr/bin/env bash
# Check that the AUR PKGBUILD installs every file setup.sh needs at runtime.
#
# Usage: check-aur-package.sh <PKGBUILD>
#
# Runs the PKGBUILD's package() on the committed repository files, with an empty
# file in place of the compiled TUI, then starts the staged setup.sh with
# --list-runs. Writes only to a temporary directory. Returns nonzero when a file
# is missing or setup.sh does not start.
set -euo pipefail

(($# == 1)) || { echo "Usage: ${0##*/} <PKGBUILD>" >&2; exit 2; }
pkgbuild=$(realpath -- "$1")
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# shellcheck disable=SC2016 # Expanded by the inner shell after it sources the PKGBUILD.
pkgname=$(bash -c 'source "$1"; printf %s "$pkgname"' _ "$pkgbuild")
source_dir="$work/src/$pkgname"
mkdir -p "$source_dir/target/release" "$work/pkg" "$work/home"
git -C "$repo_root" archive HEAD | tar -x -C "$source_dir"
: >"$source_dir/target/release/hyprland_setup_tui"

# shellcheck disable=SC2016
srcdir="$work/src" pkgdir="$work/pkg" bash -euc 'source "$1"; package' _ "$pkgbuild"

share="$work/pkg/usr/share/$pkgname"
missing=0
# setup.sh continues after a failed source, so its exit status alone can hide a
# missing file. Check each path it builds from its own directory as well.
while IFS= read -r path; do
    # A directory counts only with every file it has in the repository.
    while IFS= read -r file; do
        if [[ ! -e "$share/$file" && ! -L "$share/$file" ]]; then
            echo "Missing from package: $file" >&2
            missing=1
        fi
    done < <(cd "$source_dir" && if [[ -d $path ]]; then find "$path" ! -type d; else printf '%s\n' "$path"; fi)
done < <(
    printf '%s\n' dotfiles packages.json Wallpaper
    # shellcheck disable=SC2016 # Matches the literal variable name.
    grep -oP '\$SETUP_SCRIPT_ROOT/\K[^"]+' "$source_dir/setup.sh" | sort -u
)
((missing == 0)) || exit 1

env -i HOME="$work/home" PATH="$PATH" bash "$share/setup.sh" --list-runs
echo "Package contains every file setup.sh needs"

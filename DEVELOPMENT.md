# Development guide: Hyprland Simple Setup

[Back to README](README.md) · [Technical reference](TECHNICAL.md)

Use this guide when modifying the installer, the Rust TUI, the package registry, dotfiles helpers, CI workflows, or release scripts. Never run the unrestricted `setup.sh` against your live home directory when developing; use the guarded shell suite or `--dry-run`.

## Local development

### Prerequisites

Verified from `Cargo.toml`, `.github/workflows/ci.yml`, and `tests/run.sh`:

- Rust toolchain (edition 2024, stable) with `rustfmt` and `clippy` components.
- `bash`, `jq`, `fish`, a Lua interpreter (`lua5.4` in CI), `python3`, and standard GNU utilities.
- `shellcheck` and `desktop-file-utils` for CI script and desktop-entry checks.
- `Hyprland` is optional on a dev machine; `tests/verify_hypr_config.sh` skips when it is absent.

### Building and running the Rust TUI locally

From the repository root:

```bash
cargo run --release
```

If `setup.sh` cannot be auto-detected from the working directory, pass it explicitly:

```bash
HYPR_SETUP_PATH="$PWD/setup.sh" cargo run --release
```

The TUI invokes `setup.sh` with `NON_INTERACTIVE=true` and the configured environment variables. Enable `DRY_RUN` in the preflight screen when testing UI flows on a development machine.

## Source layout

| Path | Ownership and responsibility |
| --- | --- |
| `setup.sh` | Main Bash installer: CLI flags, system checks, package installs, dotfiles copy and Stow execution, role writers, SDDM/monitor setup, and guarded `--test-scenario` entry points. |
| `scripts/lib/setup-reliability.sh` | Run locking, per-run state directory, `meta` and `manifest.tsv` updates, approved write-path allowlist, atomic writes, sudo keepalive, and rollback. |
| `scripts/lib/agent-installers.sh` | Fixed HTTPS allowlist validation and bounded execution for optional official coding-agent installers. |
| `scripts/lib/keyboard-layout.sh` | XKB layout detection, `xkbcli` validation, and Lua/Hyprlang `input` file editing. |
| `scripts/lib/quickshell-appimages.sh` | GitHub Release API lookup, SHA-256 verification, and installation of the Quickshell AppImages for the selected bar, calendar and launcher. |
| `scripts/lib/update-waybar-roles.py` | Comment-preserving JSONC updater for owned Waybar actions and Quickshell modules. |
| `src/main.rs` | Ratatui TUI (`hyprland_setup_tui`): preflight wizard, monitor composer, live output pane, and `setup.sh` process runner. |
| `src/packages.rs` | Rust parser and validator for `packages.json` and role selection exports. |
| `packages.json` | Single source of truth for Pacman, AUR, AppImage, and official package catalogs, descriptions, required packages, and application roles. |
| `install.sh` | Pipe-safe bootstrap script that clones or updates the repo, attaches `/dev/tty` for interactive piped runs, and starts `hyprland-simple-setup` or `setup.sh`. |
| `site/` | Static landing page and demo video. The Pages workflow adds `install.sh` and the first-login screenshot as the demo poster. |
| `dotfiles/` | User dotfiles copied to `~/dotfiles` and stowed into `$HOME`, including Hyprland Lua modules, Waybar configs/scripts/tests, Fish/Kitty/Wofi/SwayNC configs, `Start_stow_solve.sh`, and `troubleshoot_with_agent.*`. |
| `system_files/` and `Wallpaper/` | SDDM configuration template and bundled default wallpapers. |
| `Documents/` | Canonical topical references for app selections, coding agents, startup triage, live TUI output, and Waybar updates. |
| `tests/` | Disposable-home shell runner (`tests/run.sh`), command stubs (`tests/stubs/`), shell tests (`tests/shell/`), registry checks (`tests/check_packages_json.sh`), and Hyprland config fixture (`tests/fixtures/hypr/assemble.sh`, `tests/verify_hypr_config.sh`). |
| `dev/` | Release script (`dev/scripts/release.fish`), AUR package smoke check (`dev/scripts/check-aur-package.sh`), release prompt tests (`dev/scripts/tests/test_release.py`), and release notes (`dev/RELEASES/`). |

## Architecture and ownership boundaries

### Package registry and role contract

Three components validate `packages.json` and must stay aligned when roles or options change:

1. `src/packages.rs` (Rust TUI deserialization, `ROLE_ORDER`, and `PackagesRoot::validate`).
2. `setup.sh` (`ROLE_NAMES`, `load_role_selections`, `prepare_package_selections`, and `configure_roles`).
3. `tests/check_packages_json.sh` (offline `jq` schema and cross-reference assertions).

At runtime, `setup.sh` writes schema-2 `~/.config/hypr/roles.json` with `.roles.<name>`, `.selected.<name>`, and `.agent_executables`, and keeps `dotfiles/` role helpers reading that file. See [Documents/app-selections.md](Documents/app-selections.md) for the runtime contract.

### Managed runtime sync and reliability boundaries

`sync_installer_managed_runtime_files` in `setup.sh` owns a curated list of runtime scripts and panel profiles copied from `dotfiles/` into an existing `~/dotfiles` tree on rerun. Add new installer-owned helper scripts to that list when existing users must receive updates without resetting `~/dotfiles`.

Run-tracked file updates use `write_file_atomic` or `edit_file_atomic` in `scripts/lib/setup-reliability.sh`:

- `hss_path_is_approved` restricts writes and rollbacks to approved roots under `$HOME/.config`, `$HOME/dotfiles/.config`, specific `$HOME/.local/` files, shell rc files, and five `/etc/*` targets (or `HSS_TEST_ETC_ROOT` under `HSS_TEST_MODE=1`).
- `hss_acquire_lock` uses `flock` on `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/lock`.
- Setup defers `INT` and `TERM` signals while `HSS_ATOMIC_ACTIVE=true` so temp-file sync and rename complete before cleanup.
- `--test-scenario roles` and `--test-scenario reliability` require `HSS_TEST_MODE=1` and exit with status `2` otherwise.

## Validation

Run these checks from the repository root. None of the default checks install system packages or modify your real home directory.

### Rust checks

```bash
cargo fmt --check
cargo clippy --locked --all-targets -- -D warnings
cargo test --locked
```

### Shell, fixture, and package registry checks

```bash
tests/run.sh
jq -e . packages.json >/dev/null
tests/check_packages_json.sh
```

To run one shell test file during development:

```bash
tests/run.sh tests/shell/waybar_updates.sh
```

`tests/run.sh` creates a fresh temporary `HOME`, `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, and `XDG_RUNTIME_DIR` for each test program and prepends `tests/stubs` to `PATH`.

CI also runs `bash -n` and `shellcheck -x` across `setup.sh`, `install.sh`, `scripts/lib/*.sh`, `tests/**/*.sh`, and the role helper scripts listed in `.github/workflows/ci.yml`, and tests `tests/shell/agent_installers.sh` with both `/bin/dash` and `/bin/bash`:

```bash
HSS_TEST_INSTALLER_SH=/bin/dash tests/run.sh tests/shell/agent_installers.sh
HSS_TEST_INSTALLER_SH=/bin/bash tests/run.sh tests/shell/agent_installers.sh
```

### Hyprland config and Python unit tests

Verify the assembled Lua Hyprland fixture when Hyprland is installed:

```bash
tests/verify_hypr_config.sh
```

`tests/verify_hypr_config.sh` exits `3` with `SKIPPED: Hyprland not installed` when `Hyprland` is not in `PATH`. Treat a skip as unverified, not a release pass.

Additional Python unit tests cover release cancellation prompts, Waybar menus and keybind parsing, and agent triage:

```bash
python3 -m unittest discover -s dev/scripts/tests
python3 -m unittest discover -s dotfiles/.config/waybar/tests
python3 -m unittest discover -s dotfiles/.local/scripts/tests
```

### Release-only live package check

Before a release, verify that every Pacman and AUR package name in `packages.json` resolves against live repositories (requires `pacman`, `curl`, `timeout`, and network access; excluded from CI):

```bash
HSS_LIVE_PACKAGE_CHECK=1 tests/check_packages_json.sh
```

`HSS_LIVE_PACKAGE_TIMEOUT` controls the per-request timeout in seconds (1 to 60, default `15`).

### AUR package smoke check

Before pushing to AUR, verify that the `PKGBUILD` stages the files setup needs. The check runs the recipe's `package()` function, so use a recipe you have reviewed:

```bash
dev/scripts/check-aur-package.sh /path/to/PKGBUILD
```

This script archives `HEAD` into a temporary directory, runs `package()` with an empty placeholder TUI binary, verifies that `dotfiles`, `packages.json`, `Wallpaper`, and every `$SETUP_SCRIPT_ROOT/...` path referenced by `setup.sh` exist in the staged package, and runs `setup.sh --list-runs`. This check catches regressions such as the published AUR `PKGBUILD` omitting `scripts/`.

## Packaging and releases

### GitHub Pages installer artifact

[The installer Pages workflow](.github/workflows/installer-pages.yml) runs when a push to `main` changes the bootstrap, the landing page, the first-login screenshot, or the workflow itself. You can also dispatch it manually on `main`. The packaging job checks the bootstrap syntax and stages the site, `/install.sh`, and the demo poster. The deployment job publishes that artifact to GitHub Pages.

### GitHub Releases and AUR release helper

- `.github/workflows/release.yml` creates or updates a source-only GitHub Release on a `v*` tag push or a release event.
- `dev/scripts/release.fish [--dry-run] [version]` automates the maintainer release sequence across five phases:
  1. Updates `version` in `Cargo.toml` and refreshes `Cargo.lock` with `cargo check`.
  2. Guides release notes under `dev/RELEASES/RELEASE_v<ver>.md`, updates `CHANGELOG.md`, prompts for README and wiki updates, and updates the version table in `SECURITY.md` on major or minor changes.
  3. Resets `pkgrel=1` in `$HOME/aur-packages/hyprland-simple-setup-git/PKGBUILD` and runs `dev/scripts/check-aur-package.sh`.
  4. Runs the maintainer `cargo-dev` checks, commits, pushes `main` and tag `v<ver>`, and runs `gh release create`.
  5. Pushes the updated package to AUR using `aur-push`.

It requires `gh`, `cargo`, `git`, and the local AUR checkout at `$HOME/aur-packages/hyprland-simple-setup-git`.

## Provenance and contribution

- Contribution process: [CONTRIBUTING.md](CONTRIBUTING.md)
- Community standards: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- Security reporting: [SECURITY.md](SECURITY.md)
- License: [GNU General Public License v3.0](LICENSE).

# Technical reference: Hyprland Simple Setup

[Back to README](README.md) · [Development guide](DEVELOPMENT.md)

Use this reference when you need unattended runs, custom bootstrap flags, manual Lua configuration, Waybar integration details, or recovery steps beyond the quick start.

## Requirements and compatibility

| Area | Requirement or supported behavior |
| --- | --- |
| Platforms | Tested on Arch Linux and EndeavourOS. `setup.sh` also recognizes `cachyos` for pacman installs and warns on unsupported distributions. |
| Account and privileges | Run as a regular user with `sudo` access. `setup.sh` exits if run as root. |
| Disk space | At least 10 GB free in `/usr`. |
| Network | You need internet access for package downloads, Git clones, Quickshell AppImages, and optional coding-agent installers. |
| Base tools | `curl`, `bash`, and `git` for the bootstrap script. `setup.sh` installs `jq`, `xdg-user-dirs`, `base-devel`, `debugedit`, and `git` when missing. |
| AUR helper | Uses `paru` if installed, else `yay`. If neither is present, `setup.sh` builds and installs `yay`. |
| Hyprland config format | Targets Hyprland 0.55 and newer with Lua configuration under `~/.config/hypr/hyprland.lua`. The retained `hyprland.conf` file is a pre-Lua backup only. |
| Architecture limit | Setup installs the Quickshell AppImages on `x86_64` only. On other architectures the default launcher opens Wofi instead, and you need to select another calendar. |

## Advanced setup

Back up important personal files before running setup. It installs system packages with `sudo`, enables SDDM, and updates files under `/etc/` and your home directory. It attempts to copy an existing `~/.config` to `~/.config.bak.<timestamp>` before applying changes.

### Bootstrap options and fallback URL

The bootstrap script at `https://hss.firstpick.dev/install.sh` clones the repository into `~/Hyprland-Simple-Setup` by default, updates an existing Git clone, and launches the installed `hyprland-simple-setup` TUI if it is in `PATH`. On a fresh system without that binary, it warns and runs `setup.sh` directly.

When you pipe `install.sh` to `bash` from a terminal, it opens `/dev/tty` for interactive prompts unless `NON_INTERACTIVE=true` is set. Pass bootstrap options after `bash -s --` and shell installer arguments after a second `--`. This example updates or clones the checkout, then previews setup:

```bash
curl -fsSL https://hss.firstpick.dev/install.sh | bash -s -- --no-tui -- --dry-run
```

If `hss.firstpick.dev` is unavailable, fetch the same bootstrap script directly from GitHub with the same options:

```bash
curl -fsSL https://raw.githubusercontent.com/firstp1ck/Hyprland-Simple-Setup/main/install.sh | bash
```

| Bootstrap option | Environment override | Default | Effect |
| --- | --- | --- | --- |
| `--repo <url>` | `HSS_REPO` | `https://github.com/firstp1ck/Hyprland-Simple-Setup.git` | Repository URL to clone. |
| `--ref <ref>` | `HSS_REF` | `main` | Branch, tag, or commit to check out. |
| `--dir <path>` | `HSS_DIR` | `$HOME/Hyprland-Simple-Setup` | Clone directory. Fails if the path exists and is not a Git repo. |
| `--update` / `--no-update` | None | `--update` | Controls the regular fetch and fast-forward pull. Bootstrap still checks out the requested ref. |
| `--tui` / `--no-tui` | None | `--tui` | Prefer `hyprland-simple-setup` when in `PATH`, or skip straight to `setup.sh`. |
| `--dry-run` | None | Off | Forwards `--dry-run` to `setup.sh`. |
| `--verbose` | None | Off | Forwards `--verbose` to `setup.sh`. |
| `-h`, `--help` | None | Off | Prints bootstrap usage and exits. |
| `-- <args...>` | None | Empty | Passes all remaining arguments to `setup.sh`. |

### Local Git clone

If you prefer to inspect the files first, clone the repository and run `setup.sh` directly:

```bash
git clone https://github.com/Firstp1ck/Hyprland-Simple-Setup.git ~/Hyprland-Simple-Setup
cd ~/Hyprland-Simple-Setup
./setup.sh
```

### Known AUR packaging issue and TUI launcher

Do not install the current `hyprland-simple-setup-git` AUR package to run setup. Its published `PKGBUILD` copies `dotfiles`, `Wallpaper`, `system_files`, `packages.json`, and `setup.sh`, but omits `scripts/`, which `setup.sh` sources from `scripts/lib/` at startup. Use the `curl` bootstrap or a local Git clone instead until updated packaging ships `scripts/`.

After updated packaging ships, or with a local TUI build from [DEVELOPMENT.md](DEVELOPMENT.md), the `hyprland-simple-setup` launcher opens a guided preflight screen and runs `setup.sh` non-interactively:

- Move between fields with `Tab`/`Shift+Tab`, `j`/`k`, or Up/Down.
- Toggle booleans with `Space` or Left/Right, and change shell language with Left/Right.
- Press `e` or `Enter` to edit text fields such as keyboard layout, wallpaper directory, and monitor config. Press `Enter` to save or `Esc` to cancel.
- Open **Applications** with `Enter` to pick per-role apps and primary choices. See [Application selections](Documents/app-selections.md).
- Scroll live installation output without pausing setup. See [Live setup output](Documents/setup-output.md).
- Set `HYPR_SETUP_PATH=~/Hyprland-Simple-Setup/setup.sh` if the TUI cannot auto-detect `setup.sh`.

## Usage reference

`setup.sh` does not implement a `--help` flag; unknown options print a warning and setup continues.

| Command | Result and limits |
| --- | --- |
| `./setup.sh` | Runs the full interactive installation and configuration workflow. |
| `./setup.sh --dry-run` | Previews setup commands and tracked file changes, and writes a run record. Skips sudo password capture and validation. |
| `./setup.sh --verbose` | Prints each executed command and its exit status. |
| `./setup.sh --configure-monitor` | Runs only monitor configuration and updates `monitors.lua` and `change_wallpaper.lua`. Acquires the run lock and creates a run record. |
| `./setup.sh --configure-sddm` | Runs only SDDM theme configuration and `/etc/sddm.conf.d/sddm.conf`. Requires SDDM to be installed. |
| `./setup.sh --init-dotfiles-git` | Initializes a local Git repository in `~/dotfiles` with no remote and creates an initial snapshot commit. |
| `./setup.sh --list-runs` | Prints recorded run IDs with start time, end time, and exit code. |
| `./setup.sh --show-keyboard-layout` | Prints the detected keyboard layout and its source as `<layout><TAB><source>`, or validates `KEYBOARD_LAYOUT_OVERRIDE`. |
| `./setup.sh --rollback <run-id>` | Restores setup-managed files recorded for `<run-id>`. Combine with `--dry-run` to preview the rollback first. |

## Configuration

### Unattended environment variables

You can drive `setup.sh` non-interactively by exporting environment variables before running it. For application role variables (`ROLE_<NAME>` and `ROLE_<NAME>_PACKAGES`), see [Application selections](Documents/app-selections.md).

| Variable | Default | Required | Purpose |
| --- | --- | --- | --- |
| `NON_INTERACTIVE` | `false` | For unattended runs | Skips interactive prompts and uses defaults or overrides. |
| `SUDO_PASSWORD` | Unset | When `NON_INTERACTIVE=true` and not `--dry-run` | Password passed to `sudo -S` for privileged setup steps. Never put a real password in shell history or committed files. |
| `PROMPT_DEFAULT_YN` | `y` | No | Default yes/no answer in non-interactive mode. |
| `AUTO_CONTINUE_ON_WARNINGS` | `false` | No | Set to `true` to continue when wallpaper validation or `~/.config` backup warns in non-interactive mode. |
| `SHELL_LANGUAGE_CHOICE_OVERRIDE` | `1` in non-interactive mode | No | Selects shell locale: `1` (`de_CH`), `2` (`de_DE`), or `3` (`en_US`). Takes precedence over legacy `FISH_LANGUAGE_CHOICE_OVERRIDE`. |
| `KEYBOARD_LAYOUT_OVERRIDE` | Auto-detected | No | XKB layout (`us`, `gb`, `ch:fr`, `us,ru`) or `keep`. |
| `WALLPAPER_DIR` / `WALLPAPER_DIR_OVERRIDE` | `<repo>/Wallpaper` | No | Source folder copied into your pictures `Wallpapers` folder. |
| `MONITOR_SETUP_ENABLED` | `false` | No | Set to `true` to apply `MONITOR_CONFIG` or interactive monitor setup in non-interactive mode. |
| `MONITOR_CONFIG` | Unset | When `MONITOR_SETUP_ENABLED=true` without Hyprland | Semicolon-separated `name:WxH@Hz:scale` entries, for example `DP-1:2560x1440@144:1.0;HDMI-A-1:1920x1080@60:1.0`. |
| `DOTFILES_GIT_INIT` | Unset | No | Set to `true` or `false` to control local Git init in `~/dotfiles` without prompting. |
| `HYPRLAND_SETUP_DIR` | Auto-detected | No | Explicit path to the repository checkout containing `dotfiles/` and `packages.json`. |
| `HYPR_SETUP_PATH` | Auto-detected | No | Explicit path to `setup.sh` used by the TUI and fallback directory detection. |
| `SELECTED_PACMAN_PACKAGES`, `SELECTED_AUR_PACKAGES` | Registry defaults | Must be set together or both unset | Replaces non-role package sets while still keeping required and role-selected packages. |
| `USER_ADDED_PACMAN_PACKAGES`, `USER_ADDED_AUR_PACKAGES` | Unset | No | Space- or comma-separated extra packages added to the install lists. |

### Shell language and locale

Choosing a shell language writes `LANG`, `LANGUAGE`, and any existing `LC_ALL` across every shell you selected:

- Choice `1`: `LANG=de_CH.UTF-8`, `LANGUAGE=de_CH:en_US`
- Choice `2`: `LANG=de_DE.UTF-8`, `LANGUAGE=de_DE:en_US`
- Choice `3`: `LANG=en_US.UTF-8`, `LANGUAGE=en_US:en`

Setup updates `~/.config/fish/conf.d/01-env.fish` if you select Fish and `${ZDOTDIR:-$HOME}/.zshrc` if you select Zsh. It also updates an existing `~/.bashrc` regardless of your shell selection. Setup synchronizes the corresponding files in `~/dotfiles` when they are not already linked through Stow.

### Keyboard layout

Keyboard layouts use XKB syntax: `layout` or `layout:variant`, such as `us`, `gb`, `ch:fr`, or comma-separated layouts such as `us,ru`. `keep` leaves an existing input configuration unchanged.

Detection picks the first available value in this order:

1. Your existing `~/.config/hypr/sources/input.lua` or `~/dotfiles/.config/hypr/sources/input.lua`, or `input.conf` on older dotfiles. If setup cannot read the layout, the default becomes `keep`.
2. The running Hyprland session, unless it reports Hyprland's built-in default `us` while the system reports a different layout.
3. The system X11 layout from `localectl`, or a mapped console keymap from `localectl` or `/etc/vconsole.conf` (for example, console keymap `uk` maps to XKB `gb`).
4. `us`, if none of the above is set.

When you configure multiple layouts, setup adds `grp:shifts_toggle` unless another group toggle is already set. Press both Shift keys to switch layouts. Put a Latin layout first because Hyprland matches shortcuts against the first layout.

Setup also applies your choice to SDDM through the system X11 keyboard setting when `localectl` is available. This affects other X11 sessions and preserves the text-console keymap. Setup rollback does not undo this setting. Use `localectl set-x11-keymap` to change it.

### Monitors and wallpapers in Lua

`~/.config/hypr/hyprland.lua` loads modular Lua files from `~/.config/hypr/sources_specific/` and `~/.config/hypr/sources/`.

- **Monitors:** `~/.config/hypr/sources_specific/monitors.lua` holds `hl.monitor(...)` and `hl.workspace_rule(...)` calls. If no explicit monitor rules exist, setup writes Hyprland's fallback rule (`output = ""`, `mode = "preferred"`, `position = "auto"`, `scale = 1`). When you run interactive monitor setup under Hyprland or supply `MONITOR_CONFIG`, setup writes per-output rules and updates the wallpaper monitor list.
- **Wallpaper directory:** Setup copies the chosen wallpaper folder into `~/Pictures/Wallpapers` (or `~/Bilder/Wallpapers` if `~/Bilder` exists and `~/Pictures` does not).
- **Wallpaper config:** `~/.config/hypr/sources_specific/change_wallpaper.lua` returns `wallpaper_dir` and `monitors`. An empty `monitors = {}` list applies wallpapers to hyprpaper's fallback target and all active outputs.
- **Changing wallpapers:** Press `Super + W` or run `~/.config/hypr/scripts/change_wallpaper.sh`. The script picks a random `.jpg`, `.jpeg`, `.png`, or `.webp` file, starts `hyprpaper` if needed, applies the wallpaper, and updates `~/.cache/wlogout/current-wallpaper`.
- **Wallpaper picker** opens with `Super + Ctrl + W`. On login, setup's startup command applies the initial wallpaper through hyprpaper IPC, then starts Quickshell Wallpaper in the background if selected. The picker opens in the setup wallpaper folder until you save a folder of your own. Picker changes apply for the current session.
- **Lock screen:** `~/.config/hypr/hyprlock.conf` sets `path = screenshot` with blur, so it locks over the current screen without needing a static wallpaper path.

### Customizing Hyprland modules and SDDM

Edit the stowed files under `~/.config/hypr/sources/` (backed by `~/dotfiles/.config/hypr/sources/`):

- `keybindings.lua` for shortcuts.
- `windows_and_workspaces.lua` for window and layer rules.
- `autostart.lua` for session startup commands.
- `look_and_feel.lua` for borders, blur, animations, and `misc` options such as `disable_hyprland_logo`.

For the login screen, setup installs the `eucalyptus-drop` theme into `/usr/share/sddm/themes/eucalyptus-drop`, configures `/etc/sddm.conf.d/sddm.conf`, and sets the Hyprland wallpaper in `/usr/share/sddm/themes/eucalyptus-drop/theme.conf.user`. If you edit `theme.conf.user`, later setup runs keep your changes.

### Waybar integrations and desktop shortcuts

When Waybar is selected, setup updates owned Waybar role actions while preserving JSONC comments and unrelated settings.

On `x86_64`, setup checks the latest GitHub releases of the Quickshell apps below, verifies each download against GitHub's SHA-256 digest, and installs it under `~/.local/share/hyprland-simple-setup/appimages/`. Waybar brings Keybindings, Music and Calendar. The launcher, calendar and wallpaper picker roles install their apps with any bar:

- **Keybindings** ([hyprland-keybindings](https://github.com/Firstp1ck/hyprland-keybindings/releases/latest)): right-click **Menu** on Waybar and choose **View Keybinds**. On first launch in a Lua Hyprland session, the app asks before attaching the editor and reloading Hyprland. Non-Lua sessions or missing AppImages fall back to `~/.config/waybar/scripts/keybinds.py`.
- **Music** ([quickshell-music](https://github.com/Firstp1ck/quickshell-music/releases/latest)): click the center music module to choose a music library and configure or connect to MPD. Middle-click toggles playback and scrolling adjusts volume.
- **Calendar** ([quickshell-calendar](https://github.com/Firstp1ck/quickshell-calendar/releases/latest)): click the clock to add accounts, or choose **Install** inside the app to enable background sync and reminders. Hover for upcoming events, or right-click to open the calendar role selected during setup, which is this app by default.
- **App Launcher** ([quickshell-launcher](https://github.com/Firstp1ck/quickshell-launcher/releases/latest)): press `Super + Space`. Setup also runs the AppImage with `--install`, which unpacks it to `~/.local/share/quickshell-launcher/` and creates `~/.local/bin/quickshell-launcher`. It starts at login and stays in the background. If it is missing or does not open, Wofi opens instead.
- **Wallpaper Picker** uses host Quickshell, hyprpaper with IPC enabled, and Python with Pillow. Its startup errors go to `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/apps/wallpaper-picker.log`. [Quickshell Wallpaper releases](https://github.com/Firstp1ck/quickshell-wallpaper/releases/latest)

Rerun setup to check for AppImage updates or retry a failed download.

For Waybar package updates, firmware updates, `.pacnew` reviews, cache cleanup, and log overrides, see [Waybar system updates](Documents/waybar-updates.md).

Bundled desktop entries in `~/.local/share/applications/` and shell helpers include:

- `Notes.desktop` launches `~/.config/hypr/scripts/notes.sh` in a terminal. `Super + code:49` runs the same script.
- `Play Music.desktop` launches `~/.config/hypr/scripts/play_music.sh` in a terminal. `Super + Ctrl + M` runs the same script.
- Role-aware launchers at `~/.config/hypr/scripts/role_exec.sh`, `~/.config/hypr/scripts/menu_exec.sh`, and `~/.config/hypr/scripts/term_exec.sh`.
- Fish aliases in `~/.config/fish/conf.d/02-aliases.fish` (`ls`/`ll` via `eza`, `top` via `btop`, `vim` via `nvim`, `df` via `duf`, `notes`, `music`, `stows`).

## Data and storage

User-visible setup files and logs live in these locations:

| Path | Contents |
| --- | --- |
| `~/dotfiles/` | Stowed dotfiles tree managed with `~/dotfiles/.local/scripts/Start_stow_solve.sh`. |
| `~/stow_solve.log` | Log written by `Start_stow_solve.sh` when resolving Stow links and conflict backups. |
| `~/.config.bak.<timestamp>` | Backup of an existing `~/.config` when the copy before installation succeeds. |
| `~/.config/hypr/roles.json` | Selected application roles, members, and verified coding-agent executable paths. |
| `~/.config/xdg-terminals.list` | Preferred terminal order used by launchers for terminal applications such as Pacsea. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/runs/<run-id>/` | Per-run `meta`, `manifest.tsv`, `backup/` snapshots, and full `log`. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/latest-run` | Run ID of the most recently finalized setup run. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/lock` | Lock file that prevents two setup runs from overlapping. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/apps/` | Stderr logs for `launcher.log`, `bar.log`, and `dock.log`. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/hyprpaper.log` | Wallpaper daemon startup log written by `change_wallpaper.sh`. |
| `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/system-update.log` | Default log for the bundled Waybar system updater. |

To inspect the latest setup log:

```bash
./setup.sh --list-runs
state_root="${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup"
latest_run=$(cat "$state_root/latest-run")
less "$state_root/runs/$latest_run/log"
```

## Security and privacy

- **Optional coding-agent installers:** Setup installs selected coding agents from fixed official HTTPS endpoints as your regular user, without passing your sudo password or ambient API keys. These scripts are mutable third-party code, run without a sandbox, and sit outside config rollback. Choose **None** for the coding-agent role to skip all downloads and executions. See [Coding agents](Documents/agents.md).
- **Explicit diagnostic handoff on startup failure:** Startup checks run on your machine. When a check fails and a supported primary coding agent is available, the notification offers a **Troubleshoot with _agent_** action. Setup sends nothing to an agent until you click that action. Clicking sends the frozen notification and a best-effort-redacted log tail to the agent and its configured provider. Redaction is best-effort and is not a secrecy guarantee. See [Startup checks and optional agent triage](Documents/startup-triage.md).
- **Quickshell AppImages:** Downloaded over HTTPS from GitHub Releases and verified against GitHub's SHA-256 digest before installation.

## Updates and recovery

### Rerunning setup with existing dotfiles

Rerunning `setup.sh` does not replace an existing `~/dotfiles` directory and does not overwrite custom files under `~/dotfiles/.config/hypr/sources/` beyond role-managed lines and selected keyboard or language settings. It refreshes installer-managed runtime helpers (such as `change_wallpaper.sh`, `Startup_check.sh`, `role_exec.sh`, Waybar update and menu scripts, and panel profiles) so bug fixes reach existing setups.

Changing an application role updates generated metadata and role-managed lines atomically without uninstalling previously installed alternatives.

### Scoped rollback

Restore the setup-managed files recorded for a single run:

```bash
./setup.sh --list-runs
./setup.sh --dry-run --rollback <run-id>
./setup.sh --rollback <run-id>
```

Before writing anything, rollback validates the run ID, `meta`, `manifest.tsv`, approved target paths, and SHA-256 digests. If a file changed after that run, rollback asks for confirmation in interactive mode and stops in non-interactive mode.

Rollback covers only the individual files recorded in that run's `manifest.tsv` (such as managed configs under `~/.config`, `~/dotfiles`, `~/.bashrc`, `~/.zshrc`, AppImages, and supported `/etc/*` files). It does not uninstall packages, reverse `systemctl` service changes, remove Stow symlinks, restore copied directory trees, undo third-party coding-agent installers, remove the unpacked App Launcher (run `~/.local/bin/quickshell-launcher --uninstall` for that), or replace `~/.config` or `~/dotfiles` as a whole. For a full `~/.config` restore, inspect the `~/.config.bak.<timestamp>` backup created before the run.

## Limits and troubleshooting

| Symptom or limitation | Check or explanation | Safe next step |
| --- | --- | --- |
| `Another setup run holds the lock` | A setup run holds the installer lock. The lock file can remain after the lock is released. | Wait for the other run to finish, then retry. |
| `scripts/lib/...: No such file or directory` after an AUR install | The current `hyprland-simple-setup-git` AUR package does not ship `scripts/`. | Run the `curl` bootstrap or clone the Git repository. |
| A text login appears after reboot | When SDDM is enabled successfully, setup moves systems using `multi-user.target` to `graphical.target`. Check the setup log for warnings if the login screen does not appear. | Sign in as your regular user and run `start-hyprland`. See [Launching Hyprland](https://wiki.hypr.land/getting-started/master-tutorial/#launching-hyprland). |
| Monitor resolution or layout is wrong | Inspect `hyprctl monitors` and `~/.config/hypr/sources_specific/monitors.lua`. | Run `./setup.sh --configure-monitor`, or edit `monitors.lua` and run `hyprctl reload`. |
| Wallpaper does not change | Check `~/.config/hypr/sources_specific/change_wallpaper.lua` and `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/hyprpaper.log`. | Verify the folder contains `.jpg`, `.jpeg`, `.png`, or `.webp` images and run `~/.config/hypr/scripts/change_wallpaper.sh`. |
| Launcher, bar, or dock fails to start | Inspect `launcher.log`, `bar.log`, or `dock.log` under `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/apps/`. | Fix the reported missing dependency or config error, then rerun setup if a managed helper is outdated. |
| Hyprland fails to start or reports a config error | Switch to a TTY with `Ctrl + Alt + F2` and inspect `journalctl -b -p err` or Hyprland logs. | Test with `hyprctl reload` in a session or temporarily simplify `~/.config/hypr/hyprland.lua`. |
| Dolphin "Open With" menu is empty or polkit prompts fail | KDE service cache or polkit agent may not be active in the session. | Run `~/.config/hypr/scripts/fix-dolphin.sh`, and check `systemctl --user status hyprpolkitagent`. |
| A shortcut does not fire | Check active bindings with `hyprctl binds` or inspect key events with `wev`. | Check `~/.config/hypr/sources/keybindings.lua` and verify the first keyboard layout is Latin. |

## Further reading

- [First-use guide](README.md)
- [Development guide](DEVELOPMENT.md)
- [Application selections](Documents/app-selections.md)
- [Coding agents](Documents/agents.md)
- [Startup checks and optional agent triage](Documents/startup-triage.md)
- [Live setup output](Documents/setup-output.md)
- [Waybar system updates](Documents/waybar-updates.md)
- [Changelog](CHANGELOG.md)
- [Security policy](SECURITY.md)

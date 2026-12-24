# Hyprland Setup

<details>
  <style>
    /* Hyprland-inspired styles */
    body {
      background-color: #232136;
      font-family: 'JetBrains Mono', monospace;
      color: #e0def4;
    }
    h1, h2, h3, h4, h5, h6 {
      color: #b9f2ff;
    }
    a {
      color: rgb(123, 130, 255);
      text-decoration: underline;
    }
  </style>
</details>

<div align="center" style="background-color: #232136; border-left: 5px solid rgb(111, 142, 235); padding: 1em; margin-bottom: 1em; color: #e0def4;">
  <h2 style="color: rgb(185, 242, 255);">Hello Fellow Hyprland Newcomers!</h2>
  <p style="font-size: 1.2em; font-weight: bold;">Welcome to my Hyprland Setup!</p>
  <p>I hope you find it useful and enjoyable.</p>
  <p style="color: #f6c177;">
    ❗ If something does not work, please <a href="https://github.com/Firstp1ck/Hyprland_simple-minimal_Setup/issues/new" rel="noopener noreferrer" style="color: rgb(123, 130, 255); text-decoration: underline;">open an issue</a> on this repository or E-Mail me directly via firstpick1992@proton.me ❗<br>
    ❗I am always open to suggestions and feedback ❗
  </p>
</div>

## Example Images

![Hyprland Minimal Setup](example_images/minimal_setup_7.png) 
![Hyprland Minimal Setup](example_images/minimal_setup_8.png)
![Hyprland Minimal Setup](example_images/minimal_setup_9.png)

## Example Terminal and Musik Visualizer

![Hyprland Minimal Setup](example_images/Kitty_cava_btop_fastfetch.png)

![Hyprland Minimal Setup](example_images/cava.gif)

## Table of Contents
- [Introduction](#introduction)
  - [Quick Start](#quick-start)
  - [TUI Testing](#tui-testing)
- [Environment Setup](#environment-setup)
- [Prerequisites](#prerequisites)
- [Setup Script Execution](#setup-script-execution)
  - [Application roles](#application-roles)
  - [Run history, logs, and rollback](#run-history-logs-and-rollback)
  - [Testing](#testing)
- [Package Installations](#package-installations)
  - [Pacman Packages](#pacman-packages)
  - [AUR Packages](#aur-packages)
- [Manuell Installation & Configuration](#manuell-installation--configuration)
- [Change Wallpaper with the Wallpaper Script](#change-wallpaper-with-the-wallpaper-script)
- [Terminal Experience](#terminal-experience)
- [Customization](#customization)
  - [Wallpaper Management](#wallpaper-management)
  - [Window Rules](#window-rules)
  - [Keybindings](#keybindings)
  - [Autostart Applications](#autostart-applications)
  - [Monitor Configuration](#monitor-configuration)
- [Troubleshooting](#troubleshooting)
  - [Display and Monitor Issues](#display-and-monitor-issues)
  - [Wallpaper Management](#wallpaper-management-1)
  - [Authentication Issues](#authentication-issues)
  - [Performance Problems](#performance-problems)
  - [Application Integration](#application-integration)
  - [Configuration Debugging](#configuration-debugging)
  - [Keybinding Issues](#keybinding-issues)
  - [Recovery Options](#recovery-options)
- [Additional Resources](#additional-resources)

## Introduction

This repository provides a minimalistic Hyprland setup designed for users who want a customizable desktop environment.

It sets up the following Components/Apps:

**Core Components**
- Graphic Drivers (Open Source)
- Audio (Pipewire)
- Login Manager (sddm). Setup enables it and switches a system that starts in text mode to graphical mode. The login background is the Hyprland wallpaper; to change it, edit `/usr/share/sddm/themes/eucalyptus-drop/theme.conf.user`. Setup keeps your changes.
- User Environment (xdg-user-dirs)
- Keyring Setup (Gnome-keyring)
- Filepicker Setup (KDE Filepicker for Dolphin)
- Monitor Setup (Custom Script)
- Lock Mechanisms (Hyprlock and Hypridle)
- Brightness Control (Hyprsunset)

**Core Applications**
- Application Launcher (Wofi)
- Task Bar (Waybar)
- Wallpaper Setup (Hyprpaper, Waypaper-git and Custom Script)
- Notification Manager (Swaync)
- Clipboard Manager (wl-clipboard)
- Screenshot Tool (Hyprshot with Satty)
- Calculator (Qalculate-gtk)
- Firewall (Firewalld)
- Browser choices: Firefox, Chromium, Vivaldi, Zen Browser, and Brave

**CLI Applications**
- Custom Stow (Stow - Custom Script for easy Config Management)
- Calendar (Calcurse)
- Neovim (Kickstarter)
- Notes with Neovim (Custom Script)
- Shell Configuration (Fish Shell - with useful aliases)
- CLI Tools for a more convenient terminal experience

**Waybar applications**
- Audio controls with Pavucontrol Qt and QasMixer
- Bluetooth and network controls through KDE settings modules
- Power screen and quick power actions
- Package, firmware, `.pacnew`, and cache maintenance actions
- CPU temperature status with detailed sensor tooltips

**Additional Applications**
- Keybindings (Extensive Keybinds with App for Overview)
- Snapshots for Btrfs-Filesystems (Timeshift)
- Snapshot Setup for Grub (grub-btrfs)
- Scratchpad for Minimizable Terminal (pyprland)
- Custom Mouse Cursor (rose-pine-hyprcursor)


### Quick Start

> **Info:** Tested on fresh user and arch installs

The page at [hss.firstpick.dev](https://hss.firstpick.dev/) shows the install command, a silent demo video, and the link to this repository.

0. **Install yay (AUR Helper)**
   ```bash
   # Check for dependencies
   sudo pacman -S git base-devel
   
   # Clone and install yay
   git clone https://aur.archlinux.org/yay.git
   cd yay
   makepkg -si
   ```

1. **Option 1: Install via curl (bootstrap)**
   ```bash
   curl -fsSL https://hss.firstpick.dev/install.sh | bash
   ```
   - Force running `setup.sh` directly (skip TUI):
     ```bash
     curl -fsSL https://hss.firstpick.dev/install.sh | bash -s -- --no-tui
     ```

   - Use `--ref <branch-or-tag>` to choose a revision and `--dir <path>` to choose the clone directory. Pass these bootstrap options after `bash -s --`.
   - Interactive setup prompts read from `/dev/tty` when you pipe the script to `bash`, unless you set `NON_INTERACTIVE=true`.
   - If `hss.firstpick.dev` is unavailable, fetch the same script from GitHub. It accepts the same `bash -s --` options:
     ```bash
     curl -fsSL https://raw.githubusercontent.com/firstp1ck/Hyprland-Simple-Setup/main/install.sh | bash
     ```

2. **Option 2: Install via AUR**
   - **Using yay:**
     ```bash
     yay -S hyprland-simple-setup-git
     ```
   - **Using paru:**
     ```bash
     paru -S hyprland-simple-setup-git
     ```
   - **After Installation:**
     ```bash
     hyprland-simple-setup
     ```

3. **Option 3: Installation via Git**
   ```bash
   git clone https://github.com/firstp1ck/Hyprland-Simple-Setup.git ~/Hyprland-Simple-Setup
   cd ~/Hyprland-Simple-Setup
   ./setup.sh
   ```
   - The script will:
     - Detect your system and prerequisites
     - Install all required packages (Pacman and AUR)
     - Verify installations
     - Guide you through configuration steps

   - Recommended: run the interactive TUI (same installer, guided preflight):
     ```bash
     cargo run --release
     ```

3. If you add new configuration files add them to the `dotfiles` folder to match your system (e.g. displays, wallpapers, and environment variables, see section: [Manuell Installation & Configuration](#manuell-installation--configuration)).

4. **Deploy dotfiles using GNU stow:**
   ```bash
   cd ~/Hyprland-Simple-Setup/dotfiles
   bash .local/scripts/Start_stow_solve.sh
   ```

5. **Edit configuration files as needed (see below for modular config structure).**

6. **Log out and log in to Hyprland, or start it from a TTY.**

7. **After Relogging the Environment should be updated and a Keybind App should be opened (if the App did not open, you can open it via Right-click on the Menu Button in the Bar)**

## TUI Testing

You can run the Rust TUI via the hyprland-simple-setup command (recommended). For development or manual runs, you can still build and run with cargo as shown below; the TUI orchestrates `setup.sh` non-interactively.

Install Rust dependencies:

```bash
sudo pacman -S rustup
rustup install stable
rustup update
rustup component add rust-analyzer
```

Clone and run the TUI:

```bash
git clone https://github.com/firstp1ck/Hyprland-Simple-Setup.git ~/Hyprland-Simple-Setup
cd ~/Hyprland-Simple-Setup
cargo run --release
```

If the script path cannot be auto-detected, pass it explicitly:

```bash
HYPR_SETUP_PATH=~/Hyprland-Simple-Setup/setup.sh cargo run --release
```

Usage (Preflight screen):
- Navigate: Tab/Shift-Tab or j/k or ↑/↓
- Change booleans: Space or ←/→
- Change shell language (1/2/3): ←/→. Applies to every shell selected in Applications, including additional shells.
- Edit text fields (keyboard layout, wallpaper dir, monitor config): press e or Enter; Enter saves; Esc cancels
- Start: focus “Start unattended install (Enter)” and press Enter

During installation, scroll output with the mouse wheel, scrollbar, or PgUp/PgDn. Home jumps to the oldest retained output; End or **Follow** resumes live scrolling. Press `v` to switch between compact and detailed output. Scrolling does not interrupt setup.

Notes:
- The TUI sets environment variables for a non-interactive run, including `NON_INTERACTIVE`, `PROMPT_DEFAULT_YN`, `SHELL_LANGUAGE_CHOICE_OVERRIDE`, `KEYBOARD_LAYOUT_OVERRIDE`, `WALLPAPER_DIR_OVERRIDE`, `MONITOR_SETUP_ENABLED`, `MONITOR_CONFIG`, and `AUTO_CONTINUE_ON_WARNINGS`.
- Shell language updates `LANG`, `LANGUAGE`, and an existing `LC_ALL` in the startup files of the selected shells. An existing `.bashrc` is updated even when Bash is not selected. `FISH_LANGUAGE_CHOICE_OVERRIDE` remains a fallback for older unattended commands; `SHELL_LANGUAGE_CHOICE_OVERRIDE` takes precedence.
- Keyboard layout uses XKB names, written as `layout` or `layout:variant`: `us`, `gb`, `ch:fr`. The default is the first of these that is set:
  1. your existing `~/dotfiles/.config/hypr/sources/input.lua`, which stays unchanged unless you choose another layout
  2. the running Hyprland session, unless it reports Hyprland's own default `us` and the system is set to something else
  3. the system setting shown by `localectl`; a console keymap such as `uk` is translated to its XKB layout `gb`
  4. `us`, if none is found

  `keep` leaves an existing input configuration alone and is the default when its layout cannot be read. For several layouts, such as `us,ru`, press both Shift keys to switch. Put a Latin layout first, because Hyprland matches shortcuts against the first one. Unattended runs use `KEYBOARD_LAYOUT_OVERRIDE`. The login screen gets the same layout through `localectl`, which also changes the default for other X11 sessions. The text console keeps its keymap, because a disk password at boot may depend on it. Rollback does not undo the login screen layout; `localectl set-x11-keymap` changes it.
- It also passes the selected packages and primary app for each application role. See [Application roles](#application-roles).
- The installer will still use `sudo` for privileged operations when needed.

## Environment Setup

- The Setup is designed to run from EndeavourOS and Arch (with Hyprland selceted in the archinstall script). 
- You may need to modify the script for other distros or environments.
- Uses stow to manage dotfiles. The stow setupscript makes backups from the original dotfiles in the home directory.

## Prerequisites
- Arch-based Linux distribution (tested on EndeavourOS and Arch, with Archinstall-Script)
- Base development tools (`git`, `sudo`)
- An AUR helper (supported: `yay`, `paru`, `pikaur`; the setup will guide you if missing)
- A directory containing your wallpapers (Will use Default Wallpapers from the Repository otherwise)
- Internet connection for package downloads

## Installation Details

- **Supported:** Arch Linux, EndeavourOS (other distros may require manual adaptation)
- **Dependencies:** All handled by the setup script (Pacman and AUR)
- **Dotfile management:** GNU stow (with backup of existing files)
- **Upgrading:** Back up custom dotfiles and port older Hyprland settings to the Lua configuration before switching. Rerunning setup refreshes managed helpers but does not replace an existing `~/dotfiles` tree.
- **Logging:** Each run writes its own log under `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/runs/`. The installer no longer writes `~/Hyprland-Simple-Setup.log`.
- **Release notes:** See `dev/RELEASES/RELEASE_v*.md` and `CHANGELOG.md`

## Project Structure

- `Setup/Start_hyprland_setup.sh` – Main interactive setup script
- `dotfiles/`
  - `.config/`
    - `hypr/` – Hyprland configs and scripts
      - `hyprland.lua` – Active Hyprland config
      - `hyprland.conf` – Retained pre-Lua backup
      - `sources_example/` – Example Lua modules with retained `.conf` backups
      - `scripts/` – Helper scripts (wallpaper, sunset, dolphin fix, etc.)
    - `waybar/` – Status bar config, style, and scripts (weather, updates)
    - `wofi/` – Application launcher config and style
    - `kitty/`, `fish/`, `swaync/`, `nvim/`, `btop/`, `cava/`, `fastfetch/`, `zellij/`, `bat/`, `satty/`, `xdg-desktop-portal/` – App configs
    - `fish/` - Shell Configurations
  - `.bashrc`, `.bash_profile` – Shell Configurations
  - `.local/scripts/Start_stow_solve.sh` – Stow deployment script

## Setup Script Execution

To install and configure Hyprland with the interactive TUI, run:
```bash
hyprland-simple-setup
```
This launches the Rust TUI, which guides you through preflight options and runs the installer unattended.

Advanced/legacy: To run the shell installer directly:
```bash
cd ~/Hyprland-Simple-Setup
./setup.sh
```

### Application roles

Choose applications independently in 18 groups:

| Selection | Groups |
| --- | --- |
| One or more | Browser, shell, terminal, multiplexer, terminal text editor |
| Zero or more | TUI file manager, GUI text editor, coding agents, ADE desktop apps |
| Exactly one | File manager, app launcher, notifications, audio interface, network interface, Bluetooth interface, calendar, bar |
| Zero or one | Dock |

Open **Applications** with Enter, then select a group in the submenu and press Enter again. Use Space to change selections and `p` to choose the primary app in a multi-select group. Escape returns one level. Optional groups offer None. Installation is blocked when a required group is empty.

Package choosers show app descriptions beside each choice. Use Up/Down to scroll, Home/End to jump to the first or last choice, and PgUp/PgDn to move five choices at a time.

Shortcuts and desktop controls use the primary app. Choosing alternatives does not uninstall existing applications. NetworkManager, BlueZ, and the audio backend remain independent of the selected interfaces.

File manager requires exactly one choice: Dolphin, Thunar, Nautilus, Nemo, or PCManFM-Qt. Dolphin is selected by default. Super+E opens the selected file manager.

The optional **TUI file manager** group offers Yazi, Ranger, lf, nnn, Midnight Commander (`mc`), and Vifm. Select any combination with Space and choose a primary with `p`; it defaults to None. Run each app by its command in a terminal, or launch the primary with `~/.config/hypr/scripts/role_exec.sh tui_file_manager`. Super+E still opens the graphical file manager.

Multiplexers are required and allow multiple selections: tmux, Zellij, and Herdr. Herdr is selected and primary by default, installed through AUR `herdr-bin`; tmux and Zellij use pacman. Ctrl+Y opens the primary multiplexer in the primary terminal.

Coding agents are optional, with Pi selected by default. Available choices are Pi, OpenCode, Claude Code, Codex CLI, Cursor CLI, Antigravity CLI, Copilot CLI, Amp, Droid, Kiro CLI, Kilo, Goose, omp and Kimi Code. Setup uses their official installers for missing selections; authentication remains manual. See [Coding agents](Documents/agents.md) for installation and rollback limits.

**ADE desktop apps** (agentic development environments) run several agent CLIs, such as Claude Code and Codex, side by side in one app. The choices are T3 Code, Orca and Paseo, all from the AUR. They are large, so nothing is selected by default.

Startup failures can offer a **Troubleshoot with your primary agent** notification action if the primary agent is Pi, OpenCode, Claude Code, Codex CLI or Cursor CLI. No agent starts until you click it. Triage tries the primary multiplexer, then other selected multiplexers, then the primary terminal. Herdr requires an existing compatible default session. See [Startup checks and triage](Documents/startup-triage.md) for diagnostic privacy and behavior.

See [Application selections](Documents/app-selections.md) for direct-installer environment variables, compatibility, and runtime details.

### Quickshell apps in Waybar

On x86-64, Waybar setup checks the latest stable GitHub release for each AppImage. It verifies downloads against GitHub's SHA-256 digests before installing them under `~/.local/share/hyprland-simple-setup/appimages/`. Rerun setup to check for updates or retry a failed download. [Hyprland Keybindings](https://github.com/Firstp1ck/hyprland-keybindings/releases/latest) · [Quickshell Music](https://github.com/Firstp1ck/quickshell-music/releases/latest) · [Quickshell Calendar](https://github.com/Firstp1ck/quickshell-calendar/releases/latest)

- **Keybindings.** Right-click the Waybar menu and choose **View Keybinds**. On first launch in a Lua-based Hyprland session, the app asks before attaching the editor to Hyprland and reloading it. Hyprlang sessions use the existing keybind viewer.
- **Music.** Click the music label to choose a library and set up or connect to MPD. Middle-click toggles playback and scrolling changes the volume.
- **Calendar.** Click the calendar clock to add accounts. Choose **Install** inside the app to enable background sync and reminders. Hover over the clock for upcoming events, or right-click to open the calendar selected during setup.

### Run history, logs, and rollback

Run state lives in:

```text
${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/
```

Each directory under `runs/` contains a `meta` file, `manifest.tsv`, backups for changed files, and that run's `log`. `latest-run` contains the most recently finalized run ID. To inspect recent runs and the latest log:

```bash
./setup.sh --list-runs
state_root="${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup"
latest_run=$(cat "$state_root/latest-run")
less "$state_root/runs/$latest_run/log"
```

Restore the setup-managed files recorded for one run with:

```bash
./setup.sh --rollback <run-id>
```

Rollback validates the run ID, manifest, backups, paths, and file digests before writing. A non-interactive rollback stops if a file changed after the recorded run. Rollback covers only files in that run's manifest. It does not uninstall packages, reverse service changes, remove Stow links, restore copied directory trees, or replace `~/.config` or `~/dotfiles` as a whole.

### Testing

The shell suite uses disposable homes and command stubs. It exercises guarded `HSS_TEST_MODE=1` scenarios and source-safe functions, never the unrestricted installer. Its dependencies include Bash, jq, Fish, a Lua interpreter, Python 3, and the usual GNU utilities. CI also provisions ShellCheck and desktop-file utilities:

Run these checks from the repository root; they do not install packages:

```bash
tests/run.sh
tests/check_packages_json.sh
tests/verify_hypr_config.sh
```

`tests/check_packages_json.sh` performs offline structural and schema checks by default. The release-only lookup checks pacman and AUR availability with bounded requests:

```bash
HSS_LIVE_PACKAGE_CHECK=1 tests/check_packages_json.sh
```

The live package lookup needs network access and is intentionally excluded from CI. `tests/verify_hypr_config.sh` exits `3` with a `SKIPPED` message when Hyprland is unavailable. A skip is not a release pass.

## Package Installations

The lists below cover common packages. Actual installations depend on your selections; `packages.json` contains the full catalog and required packages.

### Pacman Packages
**Core Hyprland Packages**
- hyprland (Wayland compositor)
- waybar (Status bar)
- hyprpaper (Wallpaper manager)
- hyprcursor (Cursor themes)
- wofi (Application launcher)
- hyprlock (Screen locker)
- hypridle (Idle manager)
- hyprpolkitagent (Authentication agent)
- hyprpicker (Color picker)
- hyprshot (Screenshot utility)
- hyprsunset (Night light)
- wl-clipboard & wl-clip-persist (Clipboard managers)
- hyprgraphics (Graphics utilities)
- hyprland-guiutils (Hyprland GUI utilities)
- hyprland-qt-support (Qt support)
- hyprwayland-scanner (Wayland protocol scanner)
- python-pyquery
- polkit-kde-agent

**File Management**
- dolphin (File manager)
- git (Version control)
- fd (Modern find)
- fzf (Fuzzy finder)
- stow (Dotfiles management)
- neovim (Text editor)
- xdg-user-dirs
- onefetch
- ark
- 7zip
- timeshift
- grub-btrfs
- inotify-tools
- satty

**Terminal and Shell**
- kitty (Terminal emulator)
- fish (Shell)
- konsole (KDE terminal)

**Browsers** (User-selectable during setup)
- zen-browser-bin (AUR, default)
- vivaldi (pacman)
- vivaldi-ffmpeg-codecs (pacman, required for Vivaldi)

**System Integration**
- xdg-desktop-portal-hyprland
- xdg-desktop-portal-gtk
- gnome-keyring
- network-manager-applet
- networkmanager
- nm-connection-editor
- ntfs-3g (NTFS filesystem support)
- firewalld (Firewall management)
- bluez
- bluez-utils
- blueman
- bluedevil
- kcmutils
- plasma-nm
- plasma-workspace
- plasma-systemmonitor
- pipewire
- pipewire-pulse
- pavucontrol
- pavucontrol-qt
- pulseaudio-qt
- qastools
- alsa-utils
- fwupd
- pacman-contrib
- zenity

**CLI Tools**
- bat (Modern cat)
- lsd (Modern ls)
- btop (System monitor)
- khal (Calendar)
- zoxide (Smart cd)
- lshw (Hardware lister)
- fastfetch (System info)
- tldr (Simplified man pages)
- dysk
- duf
- zellij
- calcurse
- curl
- less
- lm_sensors

**Theming and Appearance**
- ttf-jetbrains-mono-nerd
- ttf-nerd-fonts-symbols
- ttf-nerd-fonts-symbols-common
- cava (Audio visualizer)

**Calculator**
- qalculate-gtk

### AUR Packages
- xwaylandvideobridge (Screen sharing)
- waybar-module-pacman-updates-git (Package update status)
- visual-studio-code-bin (Code editor)
- lsplug (Monitor plug/unplug events)
- pacsea-bin (Package search and installation)
- usrgrp-manager-bin (User and group management)
- waypaper-git (Wallpaper manager)
- pyprland (Python bindings)
- wl-clipboard-history-git (Clipboard history)
- github-desktop-bin (GitHub client)
- rose-pine-hyprcursor (Mouse Cursor)

## Manuell Installation & Configuration

1. Clone or copy this repository to your machine.
  ```bash
  git clone https://github.com/firstp1ck/Hyprland-Simple-Setup.git ~/Hyprland-Simple-Setup
  ```
2. Copy the dotfiles to the Home directory
  ```bash
  cd ~/Hyprland-Simple-Setup
  cp dotfiles/ ~/dotfiles
  ```

2. Update the following files with your system-specific details:
   - **Wallpaper Configuration:**  
     Create or edit `~/.config/hypr/sources_specific/change_wallpaper.lua`:
     ```lua
     return {
         wallpaper_dir = "$HOME/Pictures/Wallpapers",
         monitors = { "DP-1", "HDMI-A-1" },
     }
     ```
   - **Hyprlock Wallpaper Path:**  
     Update the `background` path in `~/.config/hypr/hyprlock.conf` to match your wallpaper directory.
     
   - **Display Configuration:**  
     Create or edit `~/.config/hypr/sources_specific/monitors.lua` to match your monitor setup:
     ```lua
     hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
     hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "2560x0", scale = 1 })
     ```

   - **Environment Variables:**  
     Check `~/.config/fish/config.fish` for correct language settings:
     ```fish
     set -gx LANG de_CH.UTF-8    # Change to your locale
     set -gx LANGUAGE de_CH:en_US # Change to your language preferences
     ```
   - **Install required Packages**  
     Install all necessary packages from the [Pacman Packages](#pacman-packages) and [AUR Packages](#aur-packages) sections using your package manager.

   - **Run the Stow Script**  
     Execute the stow script to symlink all configuration files to their correct locations:
     ```bash
     cd ~/dotfiles
     bash .local/scripts/Start_stow_solve.sh
     ```

## Change Wallpaper with the Wallpaper Script

The `change_wallpaper.sh` script:
- Checks if hyprpaper is running and starts it if necessary.
- Picks a random wallpaper from your specified directory (excluding the current one).
- Applies the new wallpaper to the specified monitors.

To run the script (Default Key Shortcut: Super(mainMod) + W):
```bash
./.config/hypr/change_wallpaper.sh
```

## Terminal Experience
- **Kitty Terminal Integration**
  - Multiple layouts (splits, tabs, windows)
  - Session management and restoration
  - Custom key mappings:
    ```bash
    # Quick terminal splits
    ctrl+y -> new window
    alt+h/j/k/l -> window navigation
    ctrl+shift+y -> new tab
    ```

- **Fish Shell Enhancements**
  - Smart command history with search
  - Built-in completions and suggestions
  - Custom aliases for improved workflow:
    ```fish
    alias ls='lsd -lh --group-directories-first'
    alias top='btop'
    alias cat='bat'
    ```

- **Modern CLI Tools**
  - `bat`: Syntax highlighting for file viewing
  - `lsd`: Enhanced file listing with icons
  - `btop`: Resource monitoring with graphs
  - `fzf`: Fuzzy finding with preview
  - `fd`: Fast file search alternative

## Customization

### Wallpaper Management
- Modify supported file extensions in `change_wallpaper.sh`:
  ```bash
  # Add or remove file extensions
  WALLPAPER=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.webp" \))
  ```

### Window Rules
- Add custom window rules in `~/.config/hypr/sources/windows_and_workspaces.lua`:
  ```lua
  hl.window_rule({
      match = { class = "org.pulseaudio.pavucontrol" },
      float = true,
      center = true,
  })
  hl.window_rule({ match = { class = "zen" }, workspace = "2 silent" })
  ```

### Keybindings
- Customize shortcuts in `~/.config/hypr/sources/keybindings.lua`:
  ```lua
  hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
  hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
  hl.bind("Print", hl.dsp.exec_cmd("hyprshot --mode output"))
  hl.bind("SHIFT + Print", hl.dsp.exec_cmd("hyprshot --mode region"))
  ```

### Autostart Applications
- Add or modify autostart programs in `~/.config/hypr/sources/autostart.lua`:
  ```lua
  hl.on("hyprland.start", function()
      hl.exec_cmd("zen-browser", { workspace = "2 silent" })
      hl.exec_cmd("code", { workspace = "3" })
  end)
  ```

### Monitor Configuration
The setup provides an interactive monitor configuration workflow:

1. Detection:
   ```bash
   # Check available monitors
   hyprctl monitors
   ```

2. Configuration Process:
   - Script prompts for monitor names
   - For each monitor, specify:
     - Resolution (default: 2560x1440)
     - Refresh rate (default: 144)
     - Position (automatically calculated)

3. Configuration Storage:
   - Settings are saved to `~/.config/hypr/sources_specific/monitors.lua`
   - Format example:
     ```lua
     hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
     hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "2560x0", scale = 1 })
     ```

### Remove Default Tweaks
- Configure miscellaneous options in `sources/look_and_feel.lua`:
  ```lua
  hl.config({
      misc = {
          force_default_wallpaper = 0,
          disable_hyprland_logo = true,
      },
  })
  ```

For more customization options, refer to:
- [Hyprland Configuration Reference](https://wiki.hyprland.org/Configuring/Variables/)
- [Waybar Configuration Guide](https://github.com/Alexays/Waybar/wiki/Configuration)
- [Wofi Documentation](https://hg.sr.ht/~scoopta/wofi)

## Troubleshooting

- **Logs:** Run `./setup.sh --list-runs`, then inspect the selected run's `log` under `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/runs/`. The `latest-run` file points to the most recently finalized run.
- **Package verification:** The setup script checks and reports missing packages
- **Configuration issues:** Modular config makes it easy to isolate and fix problems
- **Scripts:** Helper scripts for common issues (e.g., fix dolphin etc.)

### Display and Monitor Issues
- Verify monitor names and configurations:
  ```bash
  # List all monitors and their current status
  hyprctl monitors
  
  # Check for any monitor hotplug events
  tail -f ~/.local/share/hyprland/hyprland.log | grep -i "monitor"
  ```
- If monitors are not detected properly:
  1. Ensure your GPU drivers are properly installed
  2. Try adding manual monitor configuration to `sources_specific/monitors.lua`
  3. Check if your display cable is properly connected

### Wallpaper Management
- Wallpaper not changing:
  ```bash
  # Check if wallpaper directory exists and has correct permissions
  ls -la $WALLPAPER_DIR
  
  # Verify hyprpaper is running
  ps aux | grep hyprpaper
  
  # Check hyprpaper socket status
  ls -l /tmp/hypr
  ```
- Invalid wallpaper formats:
  1. Ensure images are in supported formats (jpg, png, webp)
  2. Check image file permissions
  3. Run `file` command on images to verify format

### Authentication Issues
- If polkit authentication fails:
  ```bash
  # Check if polkit agent is running
  ps aux | grep polkit
  
  # Restart polkit service
  systemctl restart polkit
  ```
- For keyring issues:
  1. Verify gnome-keyring is installed and running
  2. Check if PAM is properly configured

### Performance Problems
- For slow startup or lag:
  ```bash
  # Check startup time
  hyprctl version
  
  # Monitor resource usage
  btop
  
  # Check for GPU issues
  nvidia-smi  # For NVIDIA GPUs
  radeontop   # For AMD GPUs
  ```
- Reduce animation complexity in `~/.config/hypr/sources/look_and_feel.lua` if needed

### Application Integration
- XWayland applications not working:
  ```bash
  # Check if XWayland is running
  ps aux | grep Xwayland
  
  # Verify application compatibility
  echo $XDG_SESSION_TYPE
  ```
- Screen sharing issues:
  1. Ensure xdg-desktop-portal-hyprland is installed
  2. Check if necessary protocols are supported
  3. Verify xwaylandvideobridge is running for screen sharing

### Configuration Debugging
- Parse configuration errors:
  ```bash
  # Check Hyprland logs
  less ~/.local/share/hyprland/hyprland.log
  
  # Validate config syntax
  hyprctl reload
  ```
- Common configuration fixes:
  1. Check file permissions of config files
  2. Verify paths in configuration files are absolute
  3. Ensure no syntax errors in configuration files

### Keybinding Issues
- Test if keybindings are registered:
  ```bash
  # List all active bindings
  hyprctl binds
  
  # Monitor key events
  wev  # Install wev package if needed
  ```
- For non-working shortcuts:
  1. Check for conflicts with system shortcuts
  2. Verify correct syntax in keybindings configuration
  3. Ensure required programs are installed

### Recovery Options
- If Hyprland fails to start:
  1. Switch to another TTY (Ctrl+Alt+F2)
  2. Check logs: `less ~/.local/share/hyprland/hyprland.log`
  3. Try with a minimal `~/.config/hypr/hyprland.lua`; the retained `hyprland.conf` is only a backup

For persistent issues:
- Check [Hyprland GitHub Issues](https://github.com/hyprwm/Hyprland/issues)
- Join the [Hyprland Discord](https://discord.gg/hQ6M6xbvEM)
- Review system logs: `journalctl -b -p err`

## Additional Resources
- [Hyprland Wiki](https://wiki.hyprland.org/)
- [Hyprland GitHub Repository](https://github.com/vaxerski/Hyprland)
- [Waybar GitHub Repository (Wiki)](https://github.com/Alexays/Waybar/wiki)
- [Kitty Homepage (Wiki)](https://sw.kovidgoyal.net/kitty/)
- [Fish Shell (Wiki)](https://fishshell.com/docs/current/index.html)

## Contributing & Support

- Open issues or pull requests on GitHub
- Suggestions and feedback welcome!

## License

See [LICENSE](LICENSE) for details.
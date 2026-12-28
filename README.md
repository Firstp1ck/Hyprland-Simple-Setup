# Hyprland Simple Setup

Set up a Hyprland desktop on Arch Linux or EndeavourOS. Choose your browser, terminal, shell, file manager, and other apps during setup. The bundled desktop configuration uses Hyprland's Lua format.

**[Quick start](#quick-start)** · [Main Window](#main-window) · [General usage](#general-usage) · [Technical reference](TECHNICAL.md) · [Demo video](https://hss.firstpick.dev/)

## Quick start

### Requirements

- A regular user account with `sudo` access.
- Internet access and at least 10 GB free in `/usr`.
- `curl`, `bash`, and `git`.

### Install and run setup

Back up your configuration before running setup. It uses `sudo` to install packages and enable SDDM. If your system boots to a text login, setup switches it to graphical boot. It also links files from `~/dotfiles` into your home directory.

Run this in a terminal as your regular user:

```bash
curl -fsSL https://hss.firstpick.dev/install.sh | bash
```

The bootstrap clones the repository into `~/Hyprland-Simple-Setup` and opens setup. It uses the guided terminal interface if `hyprland-simple-setup` is already installed. Otherwise it runs the interactive shell installer. For a local Git clone or the direct GitHub download, see [Advanced setup](TECHNICAL.md#advanced-setup).

### Finish setup and reach your first desktop

1. Follow the `setup.sh` prompts to pick your desktop applications, shell language, keyboard layout, wallpaper folder (defaults to the bundled wallpapers), and optional monitor layout.
2. Wait for package installation, `~/dotfiles` stow linking, and SDDM configuration to finish, then check the summary for warnings.
3. Reboot or log out, choose the Hyprland session at the login screen, and sign in. If your system boots to a text login, [start a Hyprland session from the console](TECHNICAL.md#limits-and-troubleshooting).
4. Once on the desktop, check that your wallpaper and top Waybar appear. Press `Super + Space` to open the app launcher, press `Super + E` to open your file manager, or right-click **Menu** on Waybar and choose **View Keybinds** to browse shortcuts.

To see recent setup runs:

```bash
cd ~/Hyprland-Simple-Setup
./setup.sh --list-runs
```

See [Updates and recovery](TECHNICAL.md#updates-and-recovery) to find the full log or restore files managed by a specific run.

## Main Window

![Hyprland desktop after first login showing the Hyprland logo wallpaper and Waybar along the top](example_images/first-login.png)

This example shows the Hyprland logo wallpaper and Waybar. The bar opens the launcher, switches workspaces, and gives you access to system controls.

## Common feature previews

### Searchable keybindings

![Keybindings window open over the Hyprland desktop showing a search bar, category filters, and shortcut list](example_images/keybindings.png)

Right-click **Menu** on Waybar and choose **View Keybinds** to search shortcuts by title, keys, or section. On `x86_64` Lua sessions, the Quickshell Keybindings app lets you edit and reload bindings.

### Package search with Pacsea

![Pacsea terminal interface showing Arch Linux package search results, package details, and shortcut keys](example_images/pacsea.png)

If you installed Pacsea, open it from the app launcher or terminal to search Arch repositories and the AUR, inspect package details, and queue installs.

## General usage

### Everyday shortcuts

- `Super + Space`: open the application launcher. The default, [Quickshell Launcher](https://github.com/Firstp1ck/quickshell-launcher), also finds files, calculates and converts currencies.
- `Super + E`: open your selected file manager.
- `Super + F`: open your selected browser.
- `Super + C`: open your selected editor.
- `Ctrl + Y`: open your primary terminal multiplexer.
- `Super + Ctrl + W` opens the selected wallpaper picker. On x86-64, the default is Quickshell Wallpaper.
- `Super + W`: switch to a random wallpaper from your wallpaper folder, or run `~/.config/hypr/scripts/change_wallpaper.sh`.
- `Super + L`: lock the screen.

### Waybar controls

- Click **Updates** on Waybar to review and run system updates in your terminal, or right-click it for firmware updates, `.pacnew` reviews, cache cleanup, and the update log. See [Waybar system updates](Documents/waybar-updates.md).
- Click the audio, network, Bluetooth, calendar, and music modules to open the matching controls for the apps you selected.

### Change selections or rerun setup

Rerun `~/Hyprland-Simple-Setup/setup.sh` whenever you want to switch selected applications or refresh installer-managed helper scripts. Rerunning preserves your existing `~/dotfiles` tree and custom Hyprland modules, and it does not uninstall apps you installed earlier.

See [Configuration](TECHNICAL.md#configuration) to change your keyboard layout, displays, wallpaper, or login theme.

## What you can do

- **[Choose your desktop apps](Documents/app-selections.md):** pick independent primary and extra apps across browsers, shells, terminals, multiplexers, file managers, editors, bars, notifications, and optional tools without hardcoding one stack.
- **[Manage modular Lua dotfiles](TECHNICAL.md#monitors-and-wallpapers-in-lua):** edit separated files under `~/.config/hypr/sources/` and `~/.config/hypr/sources_specific/` stowed from `~/dotfiles`.
- **[Use coding agents](Documents/agents.md):** select optional CLI installers and choose [ADE desktop apps](Documents/app-selections.md#ade-desktop-apps) such as T3 Code, Orca, or Paseo. When a startup check fails, diagnostic data is shared only if you click the [troubleshooting action](Documents/startup-triage.md).
- **[Keep system maintenance in Waybar](Documents/waybar-updates.md):** run Arch and AUR updates, review `.pacnew` files, and check optional x86-64 Quickshell apps for keybindings, music, and calendar.

## More guides and reference

- <a id="setup-script-execution"></a>[Advanced setup, flags, and unattended runs](TECHNICAL.md#advanced-setup): `setup.sh` options, TUI launcher status, and the raw GitHub fallback URL
- <a id="application-roles"></a>[Application selections and environment variables](Documents/app-selections.md)
- <a id="run-history-logs-and-rollback"></a>[Run history, logs, and rollback](TECHNICAL.md#updates-and-recovery)
- <a id="customization"></a>[Customization, keyboard layout, and Lua config paths](TECHNICAL.md#configuration)
- <a id="troubleshooting"></a>[Troubleshooting and recovery](TECHNICAL.md#limits-and-troubleshooting)
- [Live TUI output controls](Documents/setup-output.md)
- [Development guide](DEVELOPMENT.md) and [Contributing](CONTRIBUTING.md)

## Community and support

[Report a bug](https://github.com/Firstp1ck/Hyprland-Simple-Setup/issues)

Include your distribution, the relevant log from `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/runs/`, and the steps that triggered the issue. Report security vulnerabilities privately using the instructions in [SECURITY.md](SECURITY.md).

## License

[GNU General Public License v3.0](LICENSE)

# Application selections

The setup UI manages 19 independent application roles. Browser, shell, terminal, multiplexer, TUI file manager, TUI editor, GUI editor, coding agents, and ADE desktop apps may contain multiple installed choices; each nonempty role has one primary choice used by shortcuts and integrations. The required multiplexer role defaults to Herdr and also offers tmux and Zellij. File manager, notifications, bar, calendar, Bluetooth, network, audio, launcher, wallpaper picker, and dock are single-choice roles. TUI file manager, GUI editor, dock, coding agents, and ADE desktop apps may be set to **None**.

## TUI controls

Open **Applications** with Enter from the main preflight window. The submenu lists the groups and their current selections, with a short explanation of the highlighted app type below the list. Use Up/Down to choose a group, then Enter to open its package chooser.

The package chooser has two columns: app names on the left and wrapped descriptions on the right. The app-type explanation is in its own titled frame above the choices, separated by a blank row. Names retain selection markers, package sources and TUI labels. Row heights accommodate wrapping in either column, including optional None. The chooser grows to fit all entries when space permits; very short windows prioritize the focused row over the description panel. On smaller terminals, Up/Down scrolls the choices; Home/End jumps to the first/last choice and Page Up/Down moves five choices. The position indicator shows where you are in the list.

Use Space to select or clear an option. Single-choice groups replace the previous choice. In multi-choice groups, press `p` on a selected app to make it primary. Enter, Escape, or `q` returns to the group list; Escape or `q` from that list returns to the main window. Selections and the focused group are retained.

Required groups may be temporarily empty while editing, but installation cannot start until all have a selection. Optional groups have a None entry.

## Installer environment

For each role, the installer accepts two variables:

- `ROLE_<NAME>`: the primary package.
- `ROLE_<NAME>_PACKAGES`: a space-separated membership list.

For example:

```sh
ROLE_BROWSER=firefox \
ROLE_BROWSER_PACKAGES='firefox chromium' \
ROLE_MULTIPLEXER=zellij \
ROLE_MULTIPLEXER_PACKAGES='tmux zellij' \
ROLE_FILE_MANAGER=thunar \
ROLE_TUI_FILE_MANAGER=yazi \
ROLE_TUI_FILE_MANAGER_PACKAGES='yazi ranger lf nnn mc vifm' \
ROLE_DOCK= \
ROLE_DOCK_PACKAGES= \
ROLE_AGENT= \
ROLE_AGENT_PACKAGES= \
ROLE_ADE=t3code-bin \
ROLE_ADE_PACKAGES='t3code-bin paseo-bin' \
./setup.sh
```

Unset variables use the catalog default. If `roles.json` has a wallpaper picker choice, setup uses that choice as the picker default on reruns. When `setup.sh` is run interactively without role variables, it prompts for numbered choices; multiple roles accept several numbers and then a primary choice, while optional roles expose `0) None`. A scalar without a list remains compatible with older callers and selects that one package. Empty values disable only optional roles. Package names are validated literally; shell expressions are never evaluated.

## Runtime schema

The installer writes `~/.config/hypr/roles.json` with schema version 2:

- `.roles.<name>` contains the primary option metadata, or `null` for a disabled optional role.
- `.selected.<name>` contains metadata for every selected member.
- `.agent_executables` maps selected agent IDs to verified absolute executable paths found after the installer stage.
- command arguments remain JSON arrays and are passed as separate argv fields.

Scripts use `role_exec.sh` to launch the primary application. Terminal applications are wrapped by the selected terminal. The preferred-multiplexer shortcut runs the primary multiplexer once through that terminal, preserving each argument literally rather than nesting another terminal command. If the GUI editor is disabled, explicit editor actions open the TUI editor in that terminal; it is not autostarted. App launchers open terminal programs, such as Pacsea, through `xdg-terminal-exec`; setup puts the primary terminal first in `~/.config/xdg-terminals.list`.

The generated `apps.multiplex` and `$multiplex` values are complete terminal actions. Setup migrates the exact former stock shortcuts to execute them directly. Custom bindings are not rewritten: if they prepend a terminal wrapper to either variable, remove that wrapper to avoid nesting terminals.

## Desktop controls

File manager requires exactly one of Dolphin, Thunar, Nautilus, Nemo, or PCManFM-Qt, with Dolphin selected by default. Setup updates `apps.file_manager` and `$fileManager` so Super+E launches the selected app through `role_exec.sh file_manager`. Existing file managers are not uninstalled.

The optional TUI file manager role offers Yazi, Ranger, lf, nnn, Midnight Commander (`mc`), and Vifm. It defaults to None and accepts any combination independently of the required graphical file manager. Use Space to toggle membership and `p` to choose the primary. For the direct installer, set `ROLE_TUI_FILE_MANAGER_PACKAGES` to the selected package names and `ROLE_TUI_FILE_MANAGER` to one of them.

Run `yazi`, `ranger`, `lf`, `nnn`, `mc`, or `vifm` in a terminal, or use `~/.config/hypr/scripts/role_exec.sh tui_file_manager` to open the primary in the selected terminal. Super+E remains assigned to the graphical file manager. Selecting None clears the TUI install selection without uninstalling existing copies.

Hyprland and Waybar actions use the selected calendar, audio, Bluetooth, network, launcher, notification provider, bar, and optional dock. Quickshell Calendar is the default calendar and Quickshell Launcher the default launcher. Both come from their GitHub releases as AppImages for `x86_64`; the package source shown in the chooser is `appimage`.

**Wallpaper Picker** controls `Super+Ctrl+W`. Setup installs Quickshell Wallpaper from its x86-64 AppImage by default. Choose Waypaper in **Applications** or set `ROLE_WALLPAPER_PICKER=waypaper-git` when running `setup.sh` to install the AUR picker. Choose Waypaper on architectures without the AppImage.

Selecting `nwg-panel` for both bar and dock combines the `bar` and `dock` profiles into one generated `hss-panels` configuration and one process; nwg-panel replaces other running instances. The notification selection also writes a user D-Bus service override for `org.freedesktop.Notifications`.

Konsole uses fixed `hss-*` tab titles and separate processes for role windows, since it has no application-ID flag. The installer configures title matching for its scratchpads; other terminals retain class-based matching. GUI calendar and audio buttons use native application classes with the existing focus/float helper.

When Waybar is selected, its role action updates preserve JSONC comments, unrelated settings, and trailing-comma syntax. Selecting another bar leaves the Waybar configuration unchanged. Toggling an nwg-panel bar sends its configured real-time signal to hide or show only the bar, without stopping the shared dock.

Changing a selection and rerunning setup rewrites the generated metadata and role-managed lines atomically. Zellij's Alacritty workspace example is enabled only when Alacritty and primary Zellij are selected; Kitty keeps its existing dashboard session independently of the multiplexer choice. Multiplexers remain on-demand applications and are not startup-health processes. Rerunning setup does not uninstall previously installed alternatives. Coding-agent choices use the fixed official installer contract described in [Coding agents](agents.md); None disables agent integration without uninstalling an existing CLI. NetworkManager, BlueZ, and BlueZ utilities remain installed as required backends regardless of UI choice.

## ADE desktop apps

The optional `ade` role installs agentic development environments: desktop apps that run several agent CLIs, such as Claude Code and Codex, side by side. Apps tied to a single agent do not belong here. The role accepts any combination and defaults to None, because each app takes 500 to 900 MB.

| Choice | Package | Source | Command |
| --- | --- | --- | --- |
| T3 Code | `t3code-bin` | AUR | `t3code` |
| Orca (Stably AI) | `stably-orca-bin` | AUR | `stably-orca` |
| Paseo | `paseo-bin` | AUR | `paseo-desktop` |

The pacman package `orca` is the GNOME screen reader, not this Orca. `paseo` is Paseo's command-line tool; `paseo-desktop` opens the app. All three run as native Wayland apps without extra arguments. Open them from the app launcher, or open the primary one with `~/.config/hypr/scripts/role_exec.sh ade`. Setup does not autostart them, sign in, or install the agents they control.

## Startup errors

All launcher entry points use `menu_exec.sh`; Bemenu explicitly installs and selects its Wayland renderer. Launcher and panel stderr is appended under `${XDG_STATE_HOME:-$HOME/.local/state}/hyprland-simple-setup/apps/`:

- `launcher.log` for Quickshell Launcher, Wofi, Rofi, Fuzzel, Bemenu or tofi.
- `bar.log` and `dock.log` for the selected panel startup paths.

These logs help distinguish missing dependencies, invalid settings and compositor errors. Quickshell Launcher starts at login and stays in the background, so it opens faster. It has no dmenu mode, so Wofi is installed with it for selection menus such as the repository picker, and opens in its place if it fails. The other launchers start on demand. Rerunning setup refreshes the repo-owned helpers and panel profiles in existing dotfiles.

## Limitations

Live compatibility still depends on each application and compositor version. Some notification providers expose fewer center or do-not-disturb controls than SwayNC. Dedicated `nwg-dock-hyprland` uses its upstream defaults; the repository only supplies named `nwg-panel` bar/dock profiles.

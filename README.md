![MinimalDots Banner](assets/Banner.png)

# MinimalDots

> A calm, frosted-glass **Hyprland + Quickshell** desktop that adapts its entire palette to your wallpaper — lightweight, flexible, and built to stay out of your way.

**MinimalDots** pairs Hyprland with a customizable Quickshell bar, wallpaper-synced theming via **Matugen**, and fast Fuzzel menus for everyday workflows.

---

### Quick Map (A → Z)

**Start Here (A)** · [Showcase](#1-showcase) · [What Makes It Different](#2-what-makes-minimaldots-different) · [Quick Start](#3-quick-start) · [Updating](#4-updating)  
**Daily Use** · [Keybinds](#5-keybinds) · [Bar Controls](#6-bar-controls) · [What's Inside](#7-whats-inside)  
**Setup & Tuning** · [Customization](#8-customization) · [Dependencies](#9-dependencies) · [Manual Setup](#10-manual-setup-gnu-stow)  
**Technical (Z)** · [Directory Structure](#11-directory-structure) · [Architecture & Internals](#12-architecture--internals) · [Troubleshooting](#13-troubleshooting) · [Credits & License](#14-credits--license)

---

## 1. Showcase

### Video Showcase

[![MinimalDots Video Showcase](assets/main.png)](https://youtu.be/bQwcTDbEyOE)

> Watch on YouTube: **[youtu.be/bQwcTDbEyOE](https://youtu.be/bQwcTDbEyOE)**  
> **Music:** Lukrembo - Onion

### Notification Notch

| Notification Notch |
| :---: |
| ![Notification Notch](assets/notif.png) |

---

## 2. What Makes MinimalDots Different

- **Infinite Workspaces\*** — Jump to **any** positive workspace number (`SUPER + SHIFT + \``), switch 1–10 directly, or use the fast 11–20 submap (`SUPER + \`` then `1..9/0`). The bar shows only active/occupied workspaces and automatically **clamps and scrolls** (mouse wheel / touchpad / edge arrows) so it **never overlaps** your clock, Muslimtify, or other icons in either vertical or horizontal mode.  
  <sub>*\*Depends on Hyprland's dynamic workspace support and available memory.*</sub>
- **4-Edge Bar & Layout Modes** — Move the bar between **Left** (default), **Right**, **Top**, or **Bottom**, and switch between **Docked** and **Floating** right from the Settings GUI.
- **Click-Through Screen Hug Frame** — An optional concave-corner frame around your screen edges (`hug: true` by default) that is fully click-through and **never shrinks your window area**.
- **Notification Notch** — Notifications slide out attached to the bar edge (horizontal or vertical) and cross-fade cleanly over the center cluster.
- **True-Centered Clock, Date & Music** — The center separator and music widget stay mathematically centered while the clock and date hug inward.
- **Wallpaper-Synced Dark & Light Themes** — Pick a wallpaper and automatically recolor Quickshell, Hyprlock, Fuzzel, Kitty, Fish, Starship, and Fastfetch.
- **Bundled Muslimtify Prayer Times** — Integrated bar widget, interactive panel, countdown toggle (right-click), and settings view. Stays visible on the bar whenever toggled ON and automatically locates the `muslimtify` CLI across `PATH` and common user bin directories.
- **Fast, Frictionless Menus** — Built-in Fuzzel menus for Wi-Fi, Bluetooth, Power Profile & System Stats (click battery), Clipboard, Notification History, Power Actions, and a clean 2-step **Screenshot** menu (`Area`, `Full`, `Area (Edit)`, `Full (Edit)` + optional preset/custom delay).

---

## 3. Quick Start

> [!IMPORTANT]
> On a fresh Arch Linux install, run **[ArchSetup](https://github.com/khidir0mmku/ArchSetup)** first, then install **MinimalDots**. Already have Arch Linux configured? Skip straight to Step 2.

### Step 1 — Run ArchSetup (Fresh Arch Only)

```bash
git clone https://github.com/khidir0mmku/ArchSetup.git
cd ArchSetup
chmod +x setup.sh modules/*.sh

# Interactive menu
./setup.sh

# Or run all modules sequentially
./setup.sh --all
```

### Step 2 — Install MinimalDots

```bash
# 1. Clone into the recommended path
git clone https://github.com/khidir0mmku/MinimalDots.git ~/dots/minimaldots
cd ~/dots/minimaldots

# 2. Run the installer (optional deps install, migrates legacy links, backs up conflicts to *.bak, deploys via GNU Stow)
chmod +x ./install.sh
./install.sh
```

> **Tip:** Already have dependencies installed? Use `./install.sh --skip-deps`. Use `--links-only` to refresh symlinks and permissions, or `--dry-run` to preview changes.

### Step 3 — Reload Hyprland & Quickshell

```bash
hyprctl reload
pkill -x qs || true
qs -p ~/.config/quickshell/minimaldots &
```

---

## 4. Updating

Every 30 minutes, the bar checks `origin/main` for new commits. When updates are available, an **update icon (`󰚰`)** appears — click it, or run:

```bash
./update.sh
```

`update.sh` safely preserves your runtime user files (`settings.json`, `Theme.qml`, and Matugen-generated color files), stashes any other local edits, pulls via `git pull --ff-only`, refreshes symlinks/permissions via `install.sh --links-only`, and restarts Quickshell and Hypridle.

---

## 5. Keybinds

### Apps & Windows

| Shortcut | Action |
| :--- | :--- |
| `SUPER + A` / `SUPER + D` | Open app launcher (**Fuzzel**) |
| `SUPER + T` | Open terminal (**Kitty**) |
| `SUPER + E` | Open file manager (**Fileman**) |
| `SUPER + Q` | Close active window |
| `SUPER + W` | Toggle floating mode (auto-sized & centered) |
| `SUPER + Left Click (drag)` | Move window |
| `SUPER + Right Click (drag)` | Resize window |
| `SUPER + L` | Lock screen (**Hyprlock**) |

### Menus & Utilities

| Shortcut | Action |
| :--- | :--- |
| `SUPER + S` | Open **MinimalDots Scripts Menu** |
| `SUPER + /` | Open searchable **Keyboard Shortcuts** cheat sheet (Fuzzel) |
| `SUPER + V` | Open **Clipboard History** (`fuzzel` + `cliphist`) |
| `Print` | Open **Screenshot** menu (`Area`, `Full`, `Area (Edit)`, `Full (Edit)` + optional delay) |
| `SHIFT + Print` | Toggle **Screen Recorder** (`wf-recorder`, Area / Fullscreen, optional audio) |
| `SUPER + SHIFT + B` | Toggle bar visibility (`toggle-bar.sh`) |

### Infinite Workspaces\*

| Shortcut | Action |
| :--- | :--- |
| `SUPER + 1..9/0` | Switch to workspace 1–10 |
| `SUPER + SHIFT + 1..9/0` | Move active window to workspace 1–10 |
| `SUPER + `` ` `` then `1..9/0` | Switch to workspace 11–20 (`+ SHIFT` to move window) |
| `SUPER + SHIFT + `` ` `` | Open **Workspace Jump** (suggests 1–30, type any positive number) |
| `SUPER + CTRL + `` ` `` | Move active window via **Workspace Jump** |

### Media, Volume & Brightness

| Shortcut | Action |
| :--- | :--- |
| `XF86AudioRaiseVolume` / `XF86AudioLowerVolume` | Adjust speaker volume (`+5%` / `-5%`, capped at 100%) |
| `XF86AudioMute` / `XF86AudioMicMute` | Toggle speaker mute / microphone mute |
| `XF86MonBrightnessUp` / `XF86MonBrightnessDown` | Adjust screen brightness (`+5%` / `-5%`) |
| `XF86AudioPlay` / `XF86AudioPause` | Play / pause media playback (`playerctl`) |
| `XF86AudioNext` / `XF86AudioPrev` | Next / previous media track (`playerctl`) |

---

## 6. Bar Controls

| Icon / Widget | Action |
| :--- | :--- |
| **Arch icon (`󰣇`)** | Open Fuzzel app launcher |
| **Workspace pills** | Click to switch workspace · Scroll wheel / touchpad or click edge arrows when overflowing |
| **Muslimtify widget** | Left-click toggles the prayer times panel · Right-click toggles time / countdown |
| **Clock / Date** | Click the date to switch between date and weekday name |
| **Notification notch** | Click to dismiss the active notification |
| **Wi-Fi icon** | Open Fuzzel **Wi-Fi Menu** (`wifi-menu.sh`) |
| **Bluetooth icon** | Open Fuzzel **Bluetooth Menu** (`bluetooth-menu.sh`) |
| **Battery icon / %** | Open **Power Profile & System Stats Menu** (`power-profile-menu.sh`) |
| **Volume icon** | Open `pavucontrol` |
| **Update icon (`󰚰`)** | Appears when `origin/main` has new commits; click to run `update.sh` in Kitty |
| **Settings icon (`󰒓`)** | Open / close **MinimalDots Settings** |
| **Power icon (`󰐥`)** | Open Power Menu (**Lock**, **Restart**, **Shutdown**, **Logout**, **Sleep**) |

---

## 7. What's Inside

| Component | Location | Purpose |
| :--- | :--- | :--- |
| **Quickshell (`minimaldots`)** | `.config/quickshell/minimaldots/` | Bar, scrollable infinite workspaces, Settings GUI, About window, notification notch, Screen Hug overlay |
| **Muslimtify Plugin** | `.config/quickshell/minimaldots/plugins/muslimtify/` | Prayer times widget, panel, countdown, and settings UI |
| **Hyprland, Hyprlock & Hypridle** | `.config/hypr/` | Autostart, keybinds, window/blur/layer rules, `Bibata-Modern-Ice` cursor env vars, lock screen, and idle suspend/lock |
| **GTK 3 / GTK 4** | `.config/gtk-3.0/`, `.config/gtk-4.0/` | Default `Fluent` icon theme, `Bibata-Modern-Ice` cursor, and dark/light preference |
| **Matugen & Templates** | `.config/matugen/` | Wallpaper-matched color palettes for themed apps |
| **MinimalDots Scripts** | `.config/minimaldots/scripts/` | Menus, notifications, power profiles, screenshots, recording, wallpaper picker, theme switcher, appearance sync, Wi-Fi, Bluetooth, audio, brightness, and workspace jump |
| **Fuzzel** | `.config/fuzzel/` | App launcher & `dmenu` styled with Matugen colors and `Fluent` app icons |
| **Kitty** | `.config/kitty/` | Terminal (`shell fish`) with frosted blur and Matugen colors |
| **Fish** | `.config/fish/` | Interactive shell with Matugen colors and Starship prompt |
| **Starship** | `.config/starship.toml` | Minimal prompt with Nerd Font icons and Matugen palette |
| **Fastfetch** | `.config/fastfetch/` | Lightweight system info with Matugen colors |

---

## 8. Customization

### From the GUI (Recommended)

Click the **Settings icon (`󰒓`)** on the bar to tweak:

- Bar edge (`left`, `right`, `top`, `bottom`) and size (`barHeight`)
- `floating` vs. docked layout and `hug` (Screen Hug frame)
- Module visibility toggles: Wi-Fi (+ label), Bluetooth (+ label), Battery (+ label & low-battery warning), Clock, Date, Music (cover, time, controls, glow), and Muslimtify
- One-click **Reset All to Defaults**

Changes are saved automatically to [`settings.json`](.config/quickshell/minimaldots/settings.json).

### Default `settings.json`

```json
{
  "barHeight": 28,
  "barPosition": "left",
  "floating": false,
  "hug": true,
  "showWifi": true,
  "showWifiLabel": false,
  "showBluetooth": true,
  "showBluetoothLabel": false,
  "showBattery": true,
  "showBatteryLabel": true,
  "batteryLowWarning": true,
  "showClock": true,
  "showDate": true,
  "showMusic": true,
  "showMusicCover": true,
  "showMusicTime": true,
  "showMusicControls": true,
  "musicGlow": true,
  "showMuslimtify": true
}
```

### Global Theme & Layout Constants

For deeper tweaks, edit [`Theme.qml`](.config/quickshell/minimaldots/Theme.qml) **and** mirror your edits in [`quickshell-theme.qml`](.config/matugen/templates/quickshell-theme.qml) so Matugen keeps them on the next wallpaper change:

| Property | Default | Effect |
| :--- | :--- | :--- |
| `font` | `"JetBrainsMono Nerd Font"` | Font across bar, Settings, plugins, and notifications |
| `fontSize` | `12` | Base bar font size |
| `barOpacity` | `0.62` | Background opacity for bar, notch, and panels |
| `hugThickness` | `6` | Thickness of the **Screen Hug** frame |
| `hugRadius` | `12` | Concave corner radius for **Screen Hug** and **NotifNotch** |
| `minBarThickness` | `isVertical ? 36 : 24` | Minimum bar thickness |
| `maxBarThickness` | `56` | Maximum bar thickness |
| `batteryLowThreshold` | `20` | Percentage that triggers the low-battery warning |

---

## 9. Dependencies

### Install Script (Arch Linux)

```bash
chmod +x ./install-deps.sh
./install-deps.sh
```

| Flag | What It Does |
| :--- | :--- |
| `--required-only` | Install only required packages |
| `--with-optional` | Also install optional packages (`muslimtify`, `hyprpaper`) |
| `--dry-run` | Preview package lists and commands without installing |
| `-y`, `--yes` | Non-interactive mode (`--noconfirm`) |

### Package Reference

<details>
<summary><strong>Required</strong> — core compositor, bar, theming, and shell</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `hyprland` | Primary Wayland compositor (Lua config) |
| `quickshell` (`qs`) | Runs the bar, Settings, About, notification notch, Screen Hug, and Muslimtify |
| `matugen` | Generates color schemes from your wallpaper |
| `awww` & `awww-daemon` | Sets and smoothly transitions wallpapers |
| `fuzzel` | App launcher and `dmenu` menus |
| `kitty` | Primary terminal (`shell fish`) and script runner |
| `fish` | Interactive shell |
| `starship` | Minimal prompt with Nerd Font icons |
| `ttf-jetbrains-mono-nerd` | Primary UI & terminal font |
| `bash`, `python`, `gawk`, `util-linux` | Utility scripts, lockfiles (`flock`), and config helpers |
| `stow` | Deploys dotfiles symlinks cleanly into `$HOME` |
| `brightnessctl` | Screen backlight brightness control |
| `wireplumber` (`wpctl`) | Audio volume and speaker/microphone mute control |

</details>

<details>
<summary><strong>Recommended</strong> — menus, screenshots, clipboard, and desktop polish</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `pipewire` & `pipewire-pulse` | Audio server & PulseAudio compatibility layer |
| `playerctl` | Media playback control (`play/pause`, `next`, `previous`) |
| `fastfetch` | System summary on terminal startup |
| `lsd` | Icon-enabled `ls` replacement |
| `fzf` | Interactive folder browser in Wallpaper Picker |
| `networkmanager` (`nmcli`) | Wi-Fi status & Fuzzel Wi-Fi Menu |
| `bluez` & `bluez-utils` (`bluetoothctl`) | Bluetooth status & Fuzzel Bluetooth Menu |
| `wl-clipboard` (`wl-paste`, `wl-copy`) & `cliphist` | Clipboard history & screenshot copy |
| `grim`, `slurp`, `hyprpicker`, `satty` | Screenshot capture, region selection, screen freeze, and annotation |
| `wf-recorder` | Screen recording toggle (optional audio) |
| `hypridle` | Idle daemon (auto-lock & suspend) |
| `hyprlock` | Screen locker (`SUPER + L` & Power Menu) |
| `uwsm` | Session app launcher used by autostart |
| `pavucontrol` | Volume control mixer |
| `fileman` ([0znio/fileman](https://github.com/0znio/fileman)) | Default GTK4 file manager (`SUPER + E`, **Open Config**, `inode/directory`; installed via upstream `install.sh` by `install-deps.sh`) |
| `curl` | Downloads the Fileman installer |
| `libnotify` (`notify-send`) | Desktop notifications & low-battery warning |
| `xdg-utils` (`xdg-open`, `xdg-mime`) | Opening links from plugin panels and setting default MIME handlers |
| `glib2` (`gsettings`) | GTK4/Libadwaita/Electron `color-scheme`, icon theme, and cursor theme sync |
| `gsettings-desktop-schemas` | GNOME/GTK desktop interface schemas used by `gsettings` |
| `dconf` | Persistent GSettings backend required for GTK4/Fileman/`xdg-desktop-portal-gtk` icon & cursor sync |
| `fluent-icon-theme` (AUR) | Default icon theme (`Fluent-dark` in dark mode, `Fluent` in light mode; auto-installed via `install-themes.sh` if missing) |
| `bibata-cursor-theme-bin` (AUR) | Default cursor theme (`Bibata-Modern-Ice`, size `24`; XCursor + native Hyprcursor auto-installed via `install-themes.sh`) |
| `libsixel` (`img2sixel`) | Fallback image previews when not using Kitty |
| `geoclue` (`geoclue.service`) | Geolocation service (enabled & started via `systemctl`) |

</details>

<details>
<summary><strong>Optional</strong> — extras</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `muslimtify` (AUR) | CLI & daemon backend for the Muslimtify prayer times plugin |
| `hyprpaper` | Optional fallback wallpaper daemon if `awww` is unavailable |

</details>

> **Note:** Waybar is **not** used or required — Quickshell handles the entire bar, notification notch, Screen Hug frame, Settings GUI, and plugins.

---

## 10. Manual Setup (GNU Stow)

> **Prerequisite:** Install **GNU Stow** (`sudo pacman -S --needed stow`).

1. **Place the repo** at `~/dots/minimaldots` (recommended; scripts resolve through `~/.config/minimaldots/scripts/` regardless of repo path).
2. **Symlink configs into `$HOME`**:

   ```bash
   # Preview without changing anything
   cd ~/dots && stow -n -v minimaldots

   # Deploy symlinks into $HOME (~/.config/...)
   cd ~/dots && stow -v minimaldots

   # Remove symlinks later if needed
   cd ~/dots && stow -D minimaldots
   ```

   Root-level files (`README.md`, `install-deps.sh`, `install.sh`, `update.sh`, `LICENSE`, `assets/`, `.git`, `.gitignore`) are excluded automatically via [`.stow-local-ignore`](.stow-local-ignore).

   *(If Stow reports a conflict with an existing file such as `~/.config/hypr/hyprland.lua`, back it up first. Make sure `~/.config/hypr/hyprland.lua` calls `require("hypr.minimaldots")`.)*

3. **Mark scripts executable**:

   ```bash
   chmod +x ~/dots/minimaldots/.config/minimaldots/scripts/*.sh
   chmod +x ~/dots/minimaldots/.config/quickshell/minimaldots/plugins/muslimtify/scripts/*.sh
   ```

4. **Create a wallpaper folder** (searched in order: `~/Pictures/Wallpapers`, `~/Pictures/wallpapers`, `~/Wallpapers`, `~/Pictures`).
5. **Disable conflicting wallpaper daemons** (if enabled):

   ```bash
   systemctl --user disable --now hyprpaper.service
   ```

6. **Enable the Geoclue service** (recommended):

   ```bash
   sudo pacman -S --needed geoclue
   sudo systemctl enable --now geoclue.service
   ```

7. **(Optional) Enable the Muslimtify daemon**:

   ```bash
   muslimtify daemon install && muslimtify daemon status
   ```

8. **Reload Hyprland & Quickshell**:

   ```bash
   hyprctl reload
   pkill -x qs || true
   qs -p ~/.config/quickshell/minimaldots &
   ```

---

## 11. Directory Structure

```text
minimaldots/
├── assets/
│   ├── Banner.png
│   ├── main.png
│   └── notif.png
├── .stow-local-ignore
├── install.sh
├── install-deps.sh
├── update.sh
├── LICENSE
├── README.md
└── .config/
    ├── fastfetch/config.jsonc
    ├── fish/{colors.fish,config.fish}
    ├── fuzzel/{colors.ini,fuzzel.ini}
    ├── gtk-3.0/settings.ini
    ├── gtk-4.0/settings.ini
    ├── hypr/{hyprland.lua,hypridle.conf,hyprlock.conf,hyprlock-colors.conf,minimaldots.lua}
    ├── kitty/{colors.conf,kitty.conf}
    ├── matugen/
    │   ├── config.toml
    │   └── templates/
    │       ├── fastfetch-config.jsonc
    │       ├── fish-colors.fish
    │       ├── fuzzel-colors.ini
    │       ├── fuzzel.ini
    │       ├── hyprlock-colors.conf
    │       ├── kitty-colors.conf
    │       ├── quickshell-theme.qml
    │       └── starship.toml
    ├── minimaldots/scripts/
    │   ├── apply-appearance.sh
    │   ├── battery-status.sh
    │   ├── bluetooth-menu.sh
    │   ├── brightness.sh
    │   ├── clipboard.sh
    │   ├── install-themes.sh
    │   ├── menu.sh
    │   ├── notifications.sh
    │   ├── power-menu.sh
    │   ├── power-profile-menu.sh
    │   ├── screen-record.sh
    │   ├── screenshot.sh
    │   ├── setup-power-button.sh
    │   ├── shortcuts.sh
    │   ├── theme-mode.sh
    │   ├── toggle-bar.sh
    │   ├── volume.sh
    │   ├── wallpaper-picker.sh
    │   ├── wifi-menu.sh
    │   └── workspace-jump.sh
    ├── quickshell/minimaldots/
    │   ├── About.qml
    │   ├── Settings.qml
    │   ├── settings.json
    │   ├── shell.qml
    │   ├── Theme.qml
    │   ├── components/
    │   │   ├── ClockModule.qml
    │   │   ├── DateModule.qml
    │   │   ├── MusicCenter.qml
    │   │   ├── MusicWidget.qml
    │   │   ├── NotifCenter.qml
    │   │   ├── NotifNotch.qml
    │   │   ├── ScreenHug.qml
    │   │   └── Workspaces.qml
    │   └── plugins/muslimtify/
    └── starship.toml
```

---

## 12. Architecture & Internals

- **Global Singleton (`Theme.qml`)**: Holds Matugen palette colors (`bg`, `surface`, `fg`, `muted`, `primary`, `danger`), shared surface styling (`barOpacity`, `barBgColor`, `hugThickness`, `hugRadius`), and layout/module settings synced with `settings.json` via `FileView`. Always mirror property/default changes into [`.config/matugen/templates/quickshell-theme.qml`](.config/matugen/templates/quickshell-theme.qml).
- **Unified Quickshell Layers (`shell.qml`)**: `bar`, `hugWin` (`ScreenHug.qml`), and `notchWin` (`NotifNotch.qml`) share `WlrLayershell.namespace: "quickshell"` so Hyprland applies one consistent frosted-glass blur rule across all layers.
- **Collision-Free Infinite Workspaces (`Workspaces.qml` + `shell.qml`)**: `startBar` calculates `centerStartEdge` against the active center obstacle (`centerCluster`, `notifHeader`, or `rightBar` implicit size to avoid QML binding loops), then clamps `Workspaces` to `maxWorkspacesExtent`. Overflowing pills scroll smoothly via `Flickable` + `WheelHandler`, auto-follow the active workspace, and show clickable edge arrows (`‹`/`›` or `▴`/`▾`).
- **Screenshot Fuzzel & Freeze Rules (`minimaldots.lua` + `screenshot.sh`)**: Both screenshot prompts use `--namespace fuzzel-screenshot` with a dedicated `no_anim = true` Hyprland layer rule, alongside `no_anim = true` rules for `selection`, `hyprpicker`, and `wayfreeze`. Before capturing, `wait_fuzzel_closed` polls `hyprctl layers` (or `pgrep -x fuzzel`) until the menu layer is gone and pauses `0.6s` to clear compositor blur frames. During area selection, `screenshot.sh` freezes the screen via `wayfreeze` or `hyprpicker -r -z` (with automatic unfreeze cleanup and toggle-cancel safety, or `--no-freeze` / `SCREENSHOT_FREEZE=0` to disable).
- **Matugen Pipeline (`.config/matugen/config.toml`)**: Regenerates outputs for Quickshell (`Theme.qml`), Fuzzel (`colors.ini`), Kitty (`colors.conf` + `post_hook = "pkill -USR1 kitty || true"`), Fish (`colors.fish`), Starship (`starship.toml`), Fastfetch (`config.jsonc`), and Hyprlock (`hyprlock-colors.conf`).
- **Muslimtify Service (`plugins/muslimtify/Service.qml`)**: Resolves `muslimtify` from `PATH` with fallback to `~/.local/bin`, `~/.cargo/bin`, `/usr/local/bin`, and `/usr/bin`; coordinates probe `stdout`/`onExited`; and auto-retries every 30 seconds or on manual refresh if unavailable. The bar widget stays visible whenever `showMuslimtify` is ON, letting the panel report status if the CLI needs setup.
- **Appearance & File Manager Sync (`install-themes.sh` + `apply-appearance.sh` + `theme-mode.sh`)**: `install-themes.sh` auto-installs (zero-root, idempotent) the standard blue-folder **Fluent** icon theme (`Fluent`, `Fluent-light`, `Fluent-dark`) and dual **XCursor + native Hyprcursor** `Bibata-Modern-Ice` cursor theme during `install.sh`, `update.sh`, and `install-deps.sh`. `apply-appearance.sh` syncs `Fluent-dark`/`Fluent` and `Bibata-Modern-Ice` (24px) across GTK 3/4, existing `qt5ct`/`qt6ct` configs, XCursor default fallback (`index.theme`), `~/.config/environment.d/90-minimaldots-cursor.conf` (for UWSM/systemd login), `gsettings`/`dconf`, and Hyprland (`hyprctl setcursor`), while guarding `hyprctl setcursor` and `default/index.theme` so missing cursor themes never trigger a fallback to the Hyprland logo cursor. Hyprland exports `XCURSOR_PATH`, guarded `XCURSOR_*`/`HYPRCURSOR_*`, and `QT_QPA_PLATFORMTHEME=gtk3`, and Fuzzel sets `icon-theme=Fluent-dark`. On startup/install it also ensures `dev.fileman.Files.desktop` is the default `inode/directory` handler (when unset, migrating from Nautilus, or passed `--init`).
- **Installer & Updater Safety**:
  - `install.sh` resolves its own path dynamically (`BASH_SOURCE[0]`), removes legacy manual symlinks and old Stow links first, backs up conflicting non-repo files to `*.bak`, deploys with `stow --restow`, writes a protective `README.md` in `dots/`, marks scripts executable, and runs `apply-appearance.sh`.
  - `update.sh` backs up runtime user files (`settings.json`, `Theme.qml`, GTK `settings.ini`, and Matugen-generated colors), auto-stashes local changes before `git pull --ff-only`, restores user files afterward, refreshes Stow links, and restarts Quickshell and Hypridle cleanly.

---

## 13. Troubleshooting

- **Quickshell fails with `Module path ... is outside of the config folder`**  
  Keep all plugins inside `.config/quickshell/minimaldots/plugins/`.
- **Quickshell warns about Qt version mismatch after a system upgrade**  
  Rebuild the `quickshell` package (e.g., `paru -S --rebuild quickshell`).
- **Muslimtify icon appears but panel says `muslimtify not found`**  
  Install the `muslimtify` AUR package and verify with `which muslimtify && muslimtify version`, then click the refresh icon in the panel (or wait up to 30 seconds for auto-retry).
- **Recover custom edits after running `update.sh`**  
  Non-runtime local edits are preserved in Git stash. Run `git stash list` and `git stash show -p`.
- **Validate scripts and plugin tests**
  ```bash
  bash -n install.sh update.sh install-deps.sh .config/minimaldots/scripts/*.sh
  bash .config/quickshell/minimaldots/plugins/muslimtify/test/check.sh
  ```

---

## 14. Credits & License

### Credits

- **[Fileman](https://github.com/0znio/fileman)** — Default GTK4 file manager written in Rust.
- **[Fluent Icon Theme](https://github.com/vinceliuice/Fluent-icon-theme)** — Default icon theme (`Fluent-dark` / `Fluent`).
- **[Bibata Cursor](https://github.com/ful1e5/Bibata_Cursor)** — Default cursor theme (`Bibata-Modern-Ice`).
- **[Muslimtify](https://github.com/muslimtify-org/muslimtify-hyprsimple)** — Prayer times plugin bundled inside `.config/quickshell/minimaldots/plugins/muslimtify/` (kept under its own [LICENSE](.config/quickshell/minimaldots/plugins/muslimtify/LICENSE)).
- **Music (Showcase Video):** `Lukrembo - Onion`

### License

This project is licensed under the **MIT License** — see [LICENSE](LICENSE) for details.

# MinimalDots

**MinimalDots** is a clean, lightweight **Hyprland** and **Quickshell** dotfiles setup designed to blend seamlessly with dynamic color palettes generated from your wallpaper (**Matugen**).

It features a minimalist frosted-glass aesthetic, a bar that can be placed on the **Top, Bottom, Left, or Right**, a decorative **Screen Hug** frame overlay, and a **notch-style** notification system that stays fast and responsive even on modest hardware (such as an Intel i5-7200U / GeForce 930MX).

---

## Table of Contents

1. [Overview & Key Features](#1-overview--key-features)
2. [Daily Usage](#2-daily-usage)
3. [What's Included](#3-whats-included)
4. [Dependencies](#4-dependencies)
5. [Installation & Setup](#5-installation--setup)
6. [Directory Structure](#6-directory-structure)
7. [Technical Details & Architecture](#7-technical-details--architecture)
8. [Global Customization](#8-global-customization)
9. [Troubleshooting](#9-troubleshooting)

---

## 1. Overview & Key Features

- **Flexible 4-Edge Bar** — Place the bar on the **Top**, **Bottom**, **Left**, or **Right** directly from the Settings window.
- **Floating & Docked Modes** — Switch between a rounded floating bar and a full-width docked bar.
- **Screen Hug (Frame Overlay)** — Optional thin concave-cornered frame hugging the screen edges **without shrinking window area** and **fully click-through**.
- **Notification Notch** — Notifications slide in smoothly attached to the bar (vertical or horizontal) with a cross-fade over the center clock.
- **True-Centered Clock Pivot** — The center separator dot and music widget stay mathematically centered; clock and date align inward around the center pivot.
- **Muslimtify Prayer Times Plugin** — Bundled directly inside `.config/quickshell/minimaldots/plugins/muslimtify/` with a bar widget, interactive panel, countdown toggle, and full settings view.
- **Wallpaper-Synced Colors** — Pick a wallpaper with the **Wallpaper Picker** and automatically update colors across Quickshell, **Hyprlock**, **Fuzzel**, **Kitty**, **Fish**, **Starship**, and **Fastfetch** in **Dark / Light** mode.
- **Tree-View Settings GUI** — Configure bar height/width, position, floating/docked mode, Screen Hug, and individual module toggles with a single **Reset All to Defaults** button.
- **Fuzzel Wi-Fi & Bluetooth Menus** — Click the Wi-Fi or Bluetooth icons to connect, disconnect, forget, rescan, or toggle radios.
- **Dynamic Workspaces** — Displays active/occupied workspaces only, plus quick jumping to workspaces 1–30+.

---

## 2. Daily Usage

### Keybinds

| Shortcut | Action |
| :--- | :--- |
| `SUPER + A` / `SUPER + D` | Open app launcher (**Fuzzel**) |
| `SUPER + T` | Open terminal (**Kitty**) |
| `SUPER + E` | Open file manager (**Nautilus**) |
| `SUPER + Q` | Close active window |
| `SUPER + W` | Toggle *floating* mode on active window (auto-sized & centered) |
| `SUPER + Left Click (drag)` | Move window |
| `SUPER + S` | Open **MinimalDots Scripts Menu** (Screenshot, Screen Recorder, Wallpaper Picker, Dark/Light Mode, Workspace Jump, Clipboard, Wi-Fi Menu, Bluetooth Menu, Install Dependencies, Install MinimalDots, Update MinimalDots, Keyboard Shortcuts, Power Menu) |
| `SUPER + /` | Open searchable **Keyboard Shortcuts** cheat sheet (Fuzzel) |
| `SUPER + L` | Lock screen (**Hyprlock**) |
| `SUPER + V` | Open **Clipboard History** menu (**Fuzzel** + `cliphist`) |
| `Print` | Open **Screenshot** menu (Area, Fullscreen, Edit in Satty) |
| `SHIFT + Print` | Toggle **Screen Recorder** (Area / Fullscreen, optional audio) |
| `SUPER + SHIFT + 1..9/0` | Move active window to workspace 1–10 |
| `SUPER + `` ` `` then `1..9/0` | Enter submap to switch to workspace 11–20 (+ `SHIFT` to move window) |
| `SUPER + SHIFT + `` ` `` | Open **Workspace Jump** (type any workspace number; suggests 1–30) |
| `SUPER + CTRL + `` ` `` | Move active window via **Workspace Jump** |
| `SUPER + SHIFT + B` | Toggle bar (calls `~/.local/bin/toggle-bar.sh` if present) |

### Bar Controls

- **Arch icon (`󰣇`)**: Opens Fuzzel launcher.
- **Workspace pills**: Click a number to switch to that workspace.
- **Muslimtify widget**: Left-click toggles the prayer times panel; right-click toggles between prayer time and countdown.
- **Clock / Date**: Click date to toggle between date and weekday name.
- **Notification Header / Notch**: Click to dismiss the active notification.
- **Wi-Fi icon**: Opens the Fuzzel **Wi-Fi Menu** (`wifi-menu.sh`).
- **Bluetooth icon**: Opens the Fuzzel **Bluetooth Menu** (`bluetooth-menu.sh`).
- **Volume icon**: Opens `pavucontrol`.
- **Update icon (`󰚰`)**: Appears automatically when new commits are available on `origin/main` (checked every 30 minutes); click to run `update.sh` in Kitty.
- **Settings icon (`󰒓`)**: Opens/closes **MinimalDots Settings**.
- **Power icon (`󰐥`)**: Opens the Power Menu (**Lock**, **Shutdown**, **Logout**, **Sleep**).

---

## 3. What's Included

| Component | Location | Purpose |
| :--- | :--- | :--- |
| **Quickshell (`minimaldots`)** | `.config/quickshell/minimaldots/` | Main bar, dynamic workspaces, Settings GUI, notification notch, Screen Hug overlay, and bundled plugins. |
| **Muslimtify Plugin** | `.config/quickshell/minimaldots/plugins/muslimtify/` | Prayer times widget, panel, countdown, and settings UI adapted for MinimalDots. |
| **Hyprland, Hyprlock & Hypridle** | `.config/hypr/` | Autostart for Quickshell, `awww-daemon`, `cliphist`, `hypridle`, keybinds, window rules, blur layer rules, minimalist **Hyprlock** theme, and auto-lock on suspend. |
| **Matugen & Templates** | `.config/matugen/` | Generates wallpaper-matched palettes for Quickshell (`Theme.qml`), Hyprlock, Fuzzel, Kitty, Fish, Starship, and Fastfetch. |
| **MinimalDots Scripts** | `.config/minimaldots/scripts/` | Fuzzel script launcher (`SUPER + S`), Keyboard Shortcuts menu (`SUPER + /`), Clipboard History (`SUPER + V`), CLI Wallpaper Picker (`fzf` + preview), Dark/Light switcher, Workspace Jump, Wi-Fi Menu, Bluetooth Menu, and Power Menu. |
| **Fuzzel Config** | `.config/fuzzel/` | App launcher & dmenu styled with Matugen colors. |
| **Kitty Config** | `.config/kitty/` | Terminal (`shell fish`), JetBrainsMono Nerd Font, frosted blur, and Matugen colors. |
| **Fish Config** | `.config/fish/` | Interactive shell with Matugen colors, `lsd` aliases, Starship prompt, and Fastfetch. |
| **Starship Config** | `.config/starship.toml` | Minimal prompt with Nerd Font icons and `[palettes.matugen]`. |
| **Fastfetch Config** | `.config/fastfetch/` | Lightweight system info with Matugen colors. |

---

## 4. Dependencies

### Required

| Package / Command | Purpose |
| :--- | :--- |
| `hyprland` (Lua config targeting 0.57.2) | Primary Wayland compositor |
| `quickshell` (`qs`) | Runs the bar, Settings, notification notch, Screen Hug, and Muslimtify plugin |
| `matugen` | Generates color schemes from wallpaper |
| `awww` & `awww-daemon` | Sets and transitions wallpapers smoothly |
| `fuzzel` | App launcher and `dmenu` menus |
| `kitty` | Primary terminal (`shell fish`, also used for interactive scripts) |
| `fish` | Interactive shell |
| `starship` | Minimal prompt with Nerd Font icons |
| `ttf-jetbrains-mono-nerd` | Primary UI & terminal font |
| `bash`, `python`, `gawk`, `util-linux` | Utility scripts, lockfiles (`flock`), and GTK config updates |

### Recommended

| Package / Command | Purpose |
| :--- | :--- |
| `fastfetch` | System summary on terminal startup |
| `lsd` | Icon-enabled `ls` replacement |
| `fzf` | Interactive folder browser in Wallpaper Picker |
| `networkmanager` (`nmcli`) | Wi-Fi status & Fuzzel Wi-Fi Menu |
| `bluez` & `bluez-utils` (`bluetoothctl`) | Bluetooth status & Fuzzel Bluetooth Menu |
| `wl-clipboard` (`wl-paste`, `wl-copy`) & `cliphist` | Clipboard history & screenshot copy |
| `grim`, `slurp`, `satty` | Screenshot capture, region selection, and annotation editor |
| `wf-recorder` | Screen recording toggle (MP4 output, optional audio) |
| `hypridle` | Idle daemon autostart |
| `hyprlock` | Minimalist screen locker (`SUPER + L` & Power Menu) |
| `uwsm` | Session app launcher used by `minimaldots.lua` autostart |
| `pavucontrol` | Volume control mixer |
| `nautilus` | File manager (`SUPER + E` and **Open Config**) |
| `libnotify` (`notify-send`) | Desktop notifications & low battery warning |
| `xdg-utils` (`xdg-open`) | Opening links from plugin panels |
| `glib2` (`gsettings`) | GTK4/Libadwaita/Electron `color-scheme` sync |
| `libsixel` (`img2sixel`) | Fallback image previews when not using Kitty |

### Optional

| Package / Command | Purpose |
| :--- | :--- |
| `muslimtify` (AUR) | CLI & daemon backend for the Muslimtify prayer times plugin |
| `hyprpaper` | Fallback wallpaper tool if `awww` is unavailable |
| `waybar` | Legacy backup bar config |

### Quick Install (Arch Linux)

```bash
chmod +x ./install-deps.sh
./install-deps.sh
```

Useful flags:
- `./install-deps.sh --required-only` — required dependencies only
- `./install-deps.sh --with-optional` — include optional packages (`muslimtify`, `hyprpaper`, `waybar`)
- `./install-deps.sh --dry-run` — preview package lists and commands without installing
- `./install-deps.sh -y` — non-interactive mode (`--noconfirm`)

---

## 5. Installation & Setup

### Quick Install (One Command)

```bash
chmod +x ./install.sh
./install.sh
```

`install.sh` optionally runs `install-deps.sh`, backs up any existing non-symlink configs to `*.bak`, symlinks everything into `~/.config/`, and marks all scripts executable. Use `./install.sh --skip-deps` to skip dependency installation.

### Updating MinimalDots

```bash
./update.sh
```

`update.sh` runs `git pull --ff-only`, refreshes symlinks and script permissions, and reloads Hyprland, Quickshell, and Hypridle.

### Manual Setup (Optional)

1. **Clone/place the repo** at `~/dots/minimaldots` (default paths in scripts and `minimaldots.lua` reference this location).
2. **Symlink configs into `~/.config/`**:

   ```bash
   ln -sfn ~/dots/minimaldots/.config/quickshell/minimaldots ~/.config/quickshell/minimaldots
   ln -sfn ~/dots/minimaldots/.config/matugen ~/.config/matugen
   ln -sfn ~/dots/minimaldots/.config/fuzzel ~/.config/fuzzel
   ln -sfn ~/dots/minimaldots/.config/kitty ~/.config/kitty
   ln -sfn ~/dots/minimaldots/.config/fish ~/.config/fish
   ln -sfn ~/dots/minimaldots/.config/starship.toml ~/.config/starship.toml
   ln -sfn ~/dots/minimaldots/.config/fastfetch ~/.config/fastfetch
   ln -sfn ~/dots/minimaldots/.config/hypr/minimaldots.lua ~/.config/hypr/minimaldots.lua
   ln -sfn ~/dots/minimaldots/.config/hypr/hyprlock.conf ~/.config/hypr/hyprlock.conf
   ln -sfn ~/dots/minimaldots/.config/hypr/hyprlock-colors.conf ~/.config/hypr/hyprlock-colors.conf
   ln -sfn ~/dots/minimaldots/.config/hypr/hypridle.conf ~/.config/hypr/hypridle.conf
   ```

   *(Ensure `hyprland.lua` loads `load_override("hypr.minimaldots")`.)*
3. **Make scripts executable**:

   ```bash
   chmod +x ~/dots/minimaldots/.config/minimaldots/scripts/*.sh
   chmod +x ~/dots/minimaldots/.config/quickshell/minimaldots/plugins/muslimtify/scripts/*.sh
   ```

4. **Create your wallpaper folder** (searched in order: `~/Pictures/Wallpapers`, `~/Pictures/wallpapers`, `~/Wallpapers`, `~/Pictures`).
5. **Avoid wallpaper daemon conflicts**:

   ```bash
   systemctl --user disable --now hyprpaper.service
   ```

6. **(Optional) Enable the Muslimtify daemon**:

   ```bash
   muslimtify daemon install && muslimtify daemon status
   ```

7. **Reload Hyprland & Quickshell**:

   ```bash
   hyprctl reload
   pkill -x qs || true
   qs -p ~/.config/quickshell/minimaldots &
   ```

---

## 6. Directory Structure

```text
minimaldots/
├── install.sh
├── install-deps.sh
├── update.sh
├── README.md
└── .config/
    ├── fastfetch/config.jsonc
    ├── fish/{colors.fish,config.fish}
    ├── fuzzel/{colors.ini,fuzzel.ini}
    ├── hypr/{hyprland.lua,hypridle.conf,hyprlock.conf,hyprlock-colors.conf,minimaldots.lua}
    ├── kitty/{colors.conf,kitty.conf}
    ├── matugen/
    │   ├── config.toml
    │   └── templates/
    │       ├── hyprlock-colors.conf
    │       └── quickshell-theme.qml
    ├── minimaldots/scripts/
    │   ├── bluetooth-menu.sh
    │   ├── clipboard.sh
    │   ├── menu.sh
    │   ├── power-menu.sh
    │   ├── screen-record.sh
    │   ├── screenshot.sh
    │   ├── shortcuts.sh
    │   ├── theme-mode.sh
    │   ├── wallpaper-picker.sh
    │   ├── wifi-menu.sh
    │   └── workspace-jump.sh
    ├── quickshell/minimaldots/
    │   ├── Theme.qml
    │   ├── Settings.qml
    │   ├── settings.json
    │   ├── shell.qml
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

## 7. Technical Details & Architecture

- **Global Singleton (`Theme.qml`)**: Holds Matugen colors (`bg`, `surface`, `fg`, `muted`, `primary`, `danger`), surface styling (`barOpacity`, `barBgColor`, `hugThickness`, `hugRadius`), and persisted layout/module toggles in `settings.json`.
  > **Important:** Mirror any property/logic changes made in [Theme.qml](file:///home/khidir0mmku/dots/minimaldots/.config/quickshell/minimaldots/Theme.qml) into [quickshell-theme.qml](file:///home/khidir0mmku/dots/minimaldots/.config/matugen/templates/quickshell-theme.qml) so Matugen doesn't overwrite them.
- **3 `PanelWindow` Layers in `shell.qml`**: `bar`, `hugWin` (`ScreenHug.qml`), and `notchWin` (`NotifNotch.qml`) all share `WlrLayershell.namespace: "quickshell"` for unified Hyprland glass blur.
- **Bundled Plugins**: Plugins live under `.config/quickshell/minimaldots/plugins/` so Quickshell's `qmlscanner` resolves them cleanly inside the config root.

---

## 8. Global Customization

| Property | Default | Effect |
| :--- | :--- | :--- |
| `font` | `"JetBrainsMono Nerd Font"` | Font across bar, Settings, plugins, and notifications |
| `fontSize` | `12` | Base bar font size |
| `barOpacity` | `0.62` | Global background opacity |
| `hugThickness` | `6` | Thickness of the **Screen Hug** frame |
| `hugRadius` | `12` | Concave corner radius for **Screen Hug** and **NotifNotch** |
| `minBarThickness` | `isVertical ? 36 : 24` | Minimum bar thickness |
| `maxBarThickness` | `56` | Maximum bar thickness |

---

## 9. Troubleshooting

- **Quickshell fails with `Module path ... is outside of the config folder`**
  Keep plugins inside `.config/quickshell/minimaldots/plugins/`.
- **Quickshell warns about Qt version mismatch after a system upgrade**
  Rebuild the `quickshell` package (e.g. `paru -S --rebuild quickshell`).
- **Validate syntax**
  ```bash
  bash -n install-deps.sh .config/minimaldots/scripts/*.sh
  node .config/quickshell/minimaldots/plugins/muslimtify/test/model-test.js
  ```

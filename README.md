# MinimalDots

> A calm, frosted-glass **Hyprland + Quickshell** desktop that adapts its entire palette to your wallpaper — fast, minimal, and friendly even on modest hardware.

Built to stay out of your way while looking sharp out of the box, **MinimalDots** pairs Hyprland with a customizable Quickshell bar, wallpaper-synced theming via **Matugen**, and handy Fuzzel menus for everyday tasks. It runs smoothly on older laptops too (tested on an Intel i5-7200U / GeForce 930MX).

![MinimalDots Desktop Preview](asset/preview.png)

---

### Quick Map (A → Z)

**Start Here** · [Showcase](#1-showcase) · [Highlights](#2-highlights) · [Quick Start](#3-quick-start) · [Updating](#4-updating)  
**Daily Life** · [Keybinds](#5-keybinds) · [Bar Controls](#6-bar-controls) · [What's Inside](#7-whats-inside)  
**Make It Yours** · [Customization](#8-customization) · [Dependencies](#9-dependencies) · [Manual Setup](#10-manual-setup-gnu-stow)  
**Under the Hood** · [Directory Structure](#11-directory-structure) · [Architecture & Internals](#12-architecture--internals) · [Troubleshooting](#13-troubleshooting) · [Credits & License](#14-credits--license)

---

## 1. Showcase

| Dark Mode (Wallpaper-Synced) | Light Mode (Wallpaper-Synced) |
| :---: | :---: |
| ![Dark Mode](asset/theme-dark.png) | ![Light Mode](asset/theme-light.png) |

| Vertical Bar (Left / Right) | Screen Hug Frame |
| :---: | :---: |
| ![Vertical Bar](asset/bar-vertical.png) | ![Screen Hug Frame](asset/screen-hug-notch.png) |

| Settings GUI | Muslimtify Prayer Times |
| :---: | :---: |
| ![Settings GUI](asset/settings-gui.png) | ![Muslimtify Panel](asset/muslimtify.png) |

> More screenshots (`bar-floating-docked.png`, `menus.png`, `hyprlock.png`) are coming soon — see [`asset/README.md`](asset/README.md) for the full list.

---

## 2. Highlights

- **4-Edge Bar** — Move the bar to the **Top**, **Bottom**, **Left**, or **Right** straight from the Settings window.
- **Floating or Docked** — Toggle between a rounded floating pill bar and a clean full-width docked bar.
- **Screen Hug Frame** — Optional concave-corner frame around your screen edges that is **click-through** and **never shrinks your window area**.
- **Notification Notch** — Notifications glide out attached to the bar (horizontal or vertical) and cross-fade neatly over the center clock.
- **True-Centered Clock** — The center separator and music widget stay mathematically centered while the clock and date hug inward.
- **Wallpaper-Synced Colors** — Pick a wallpaper and automatically recolor Quickshell, Hyprlock, Fuzzel, Kitty, Fish, Starship, and Fastfetch in **Dark** or **Light** mode.
- **Built-in Settings GUI** — Tweak bar size, position, layout mode, Screen Hug, and individual modules from a tree-view window, with one-click **Reset All to Defaults**.
- **Muslimtify Prayer Times** — Bundled plugin with a bar widget, interactive panel, countdown toggle, and full settings UI.
- **Fuzzel Wi-Fi & Bluetooth Menus** — Connect, disconnect, forget, rescan, or toggle radios right from the bar.
- **Dynamic Workspaces** — Shows only active/occupied workspaces, with quick jumping to workspaces 1–30+.

---

## 3. Quick Start

> [!IMPORTANT]
> On a fresh Arch Linux install, run **[ArchSetup](https://github.com/khidir0mmku/ArchSetup)** first, then install **MinimalDots** right after. Already have Arch Linux configured? Skip Step 1 and go straight to Step 2.

### Step 1 — Run ArchSetup (Recommended on Fresh Arch)

```bash
git clone https://github.com/khidir0mmku/ArchSetup.git
cd ArchSetup
chmod +x setup.sh modules/*.sh

# Interactive menu (choose one number, multiple like '1 3 4' or '1,3,4', 'a' for all, 'q' to quit)
./setup.sh

# Run all modules sequentially without the interactive menu
./setup.sh --all
```

### Step 2 — Install MinimalDots

```bash
# 1. Clone into the default expected path
git clone https://github.com/khidir0mmku/MinimalDots.git ~/dots/minimaldots
cd ~/dots/minimaldots

# 2. Run the installer (offers to install dependencies, migrates old manual links, backs up conflicts to *.bak, and deploys via GNU Stow)
chmod +x ./install.sh
./install.sh
```

> **Tip:** Already have dependencies installed? Run `./install.sh --skip-deps` (or `--links-only` to just migrate/restow symlinks and refresh script permissions, or `--dry-run` to preview).

### Step 3 — Reload Hyprland & Quickshell

```bash
# Reload Hyprland & launch Quickshell (hyprland.lua loads require("hypr.minimaldots"))
hyprctl reload
pkill -x qs || true
qs -p ~/.config/quickshell/minimaldots &
```

---

## 4. Updating

Whenever new commits land on `origin/main`, an **update icon (`󰚰`)** appears on the bar (checked every 30 minutes). Click it, or run:

```bash
./update.sh
```

`update.sh` automatically preserves your personal settings and Matugen theme colors (and backs up any other local edits to `git stash`), runs `git pull --ff-only`, migrates/restows symlinks and permissions via `install.sh --links-only`, and reloads Hyprland, Quickshell, and Hypridle.

### Migrating from Legacy Manual Symlinks

If you previously installed MinimalDots using an older `install.sh` (which created manual `ln -s` links instead of GNU Stow), make sure `stow` is installed (`sudo pacman -S --needed stow`), then run either `./update.sh` or the dedicated migration helper:

```bash
git pull
./migrate-to-stow.sh --dry-run   # Optional: preview actions
./migrate-to-stow.sh             # Unlinks old manual links, backs up conflicts to *.bak, and runs GNU Stow
```

All keybinds and Quickshell widgets now resolve scripts directly through `~/.config/minimaldots/scripts/`.

---

## 5. Keybinds

### Apps & Windows

| Shortcut | Action |
| :--- | :--- |
| `SUPER + A` / `SUPER + D` | Open app launcher (**Fuzzel**) |
| `SUPER + T` | Open terminal (**Kitty**) |
| `SUPER + E` | Open file manager (**Nautilus**) |
| `SUPER + Q` | Close active window |
| `SUPER + W` | Toggle *floating* mode (auto-sized & centered) |
| `SUPER + Left Click (drag)` | Move window |
| `SUPER + L` | Lock screen (**Hyprlock**) |

### MinimalDots Menus & Tools

| Shortcut | Action |
| :--- | :--- |
| `SUPER + S` | Open **MinimalDots Scripts Menu** (Screenshot, Screen Recorder, Wallpaper Picker, Dark/Light Mode, Toggle Bar, Workspace Jump, Clipboard, Wi-Fi, Bluetooth, Install/Update, Shortcuts, Power Menu) |
| `SUPER + /` | Open searchable **Keyboard Shortcuts** cheat sheet (Fuzzel) |
| `SUPER + V` | Open **Clipboard History** (`fuzzel` + `cliphist`) |
| `Print` | Open **Screenshot** menu (Area, Fullscreen, Edit in Satty) |
| `SHIFT + Print` | Toggle **Screen Recorder** (Area / Fullscreen, optional audio) |
| `SUPER + SHIFT + B` | Toggle bar (show / hide Quickshell bar via `toggle-bar.sh`) |

### Workspaces

| Shortcut | Action |
| :--- | :--- |
| `SUPER + 1..9/0` | Switch to workspace 1–10 |
| `SUPER + SHIFT + 1..9/0` | Move active window to workspace 1–10 |
| `SUPER + `` ` `` then `1..9/0` | Switch to workspace 11–20 (`+ SHIFT` to move window) |
| `SUPER + SHIFT + `` ` `` | Open **Workspace Jump** (type any number; suggests 1–30) |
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
| **Workspace pills** | Click a number to switch workspaces |
| **Muslimtify widget** | Left-click toggles the prayer times panel · Right-click toggles time / countdown |
| **Clock / Date** | Click the date to switch between date and weekday name |
| **Notification notch** | Click to dismiss the active notification |
| **Wi-Fi icon** | Open Fuzzel **Wi-Fi Menu** (`wifi-menu.sh`) |
| **Bluetooth icon** | Open Fuzzel **Bluetooth Menu** (`bluetooth-menu.sh`) |
| **Volume icon** | Open `pavucontrol` |
| **Update icon (`󰚰`)** | Appears when `origin/main` has new commits; click to run `update.sh` in Kitty |
| **Settings icon (`󰒓`)** | Open / close **MinimalDots Settings** |
| **Power icon (`󰐥`)** | Open Power Menu (**Lock**, **Shutdown**, **Logout**, **Sleep**) |

---

## 7. What's Inside

| Component | Location | Purpose |
| :--- | :--- | :--- |
| **Quickshell (`minimaldots`)** | `.config/quickshell/minimaldots/` | Bar, dynamic workspaces, Settings GUI, notification notch, Screen Hug overlay, and plugins |
| **Muslimtify Plugin** | `.config/quickshell/minimaldots/plugins/muslimtify/` | Prayer times widget, panel, countdown, and settings UI |
| **Hyprland, Hyprlock & Hypridle** | `.config/hypr/` | Autostart (`qs`, `awww-daemon`, `cliphist`, `hypridle`), keybinds, window/blur rules, lock screen, and suspend auto-lock |
| **Matugen & Templates** | `.config/matugen/` | Wallpaper-matched color palettes for all themed apps |
| **MinimalDots Scripts** | `.config/minimaldots/scripts/` | Scripts menu, shortcuts, clipboard, wallpaper picker (`fzf` + preview), dark/light switcher, workspace jump, Wi-Fi, Bluetooth, screenshots, recording, and power menu |
| **Fuzzel** | `.config/fuzzel/` | App launcher & `dmenu` styled with Matugen colors |
| **Kitty** | `.config/kitty/` | Terminal (`shell fish`), JetBrainsMono Nerd Font, frosted blur, and Matugen colors |
| **Fish** | `.config/fish/` | Interactive shell with Matugen colors, `lsd` aliases, Starship prompt, and Fastfetch |
| **Starship** | `.config/starship.toml` | Minimal prompt with Nerd Font icons and `[palettes.matugen]` |
| **Fastfetch** | `.config/fastfetch/` | Lightweight system info with Matugen colors |

---

## 8. Customization

### From the GUI (Easiest)

Click the **Settings icon (`󰒓`)** on the bar to configure:

- Bar edge (`top`, `bottom`, `left`, `right`) and thickness (`barHeight`)
- `floating` vs. docked layout and `hug` (Screen Hug frame)
- Visibility toggles for Wi-Fi, Bluetooth, Battery (+ low-battery warning), Clock, Date, Music (cover, time, controls, glow), and Muslimtify

Changes save automatically to [settings.json](.config/quickshell/minimaldots/settings.json).

### Global Theme & Layout Defaults

For deeper visual tweaks, edit these properties in [Theme.qml](.config/quickshell/minimaldots/Theme.qml) **and** mirror them in [quickshell-theme.qml](.config/matugen/templates/quickshell-theme.qml):

| Property | Default | Effect |
| :--- | :--- | :--- |
| `font` | `"JetBrainsMono Nerd Font"` | Font across bar, Settings, plugins, and notifications |
| `fontSize` | `12` | Base bar font size |
| `barOpacity` | `0.62` | Global background opacity for bar, notch, and frame |
| `hugThickness` | `6` | Thickness of the **Screen Hug** frame |
| `hugRadius` | `12` | Concave corner radius for **Screen Hug** and **NotifNotch** |
| `minBarThickness` | `isVertical ? 36 : 24` | Minimum bar thickness |
| `maxBarThickness` | `56` | Maximum bar thickness |
| `batteryLowThreshold` | `20` | Percentage that triggers the low-battery notification |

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
| `--with-optional` | Also install optional packages (`muslimtify`, `hyprpaper`, `waybar`) |
| `--dry-run` | Preview package lists and commands without installing |
| `-y` | Non-interactive mode (`--noconfirm`) |

### Package Reference

<details>
<summary><strong>Required</strong> — core compositor, bar, theming, and shell</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `hyprland` (Lua config targeting 0.57.2) | Primary Wayland compositor |
| `quickshell` (`qs`) | Runs the bar, Settings, notification notch, Screen Hug, and Muslimtify |
| `matugen` | Generates color schemes from your wallpaper |
| `awww` & `awww-daemon` | Sets and smoothly transitions wallpapers |
| `fuzzel` | App launcher and `dmenu` menus |
| `kitty` | Primary terminal (`shell fish`) and interactive script runner |
| `fish` | Interactive shell |
| `starship` | Minimal prompt with Nerd Font icons |
| `ttf-jetbrains-mono-nerd` | Primary UI & terminal font |
| `bash`, `python`, `gawk`, `util-linux` | Utility scripts, lockfiles (`flock`), and GTK config updates |
| `stow` | Deploys dotfiles symlinks cleanly into `$HOME` |
| `brightnessctl` | Laptop screen backlight brightness control |
| `wireplumber` (`wpctl`) | Audio volume and speaker/microphone mute control |

</details>

<details>
<summary><strong>Recommended</strong> — menus, screenshots, clipboard, and desktop polish</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `pipewire` & `pipewire-pulse` | Core audio server & PulseAudio compatibility layer |
| `playerctl` | Media playback control (`play/pause`, `next`, `previous`) |
| `fastfetch` | System summary on terminal startup |
| `lsd` | Icon-enabled `ls` replacement |
| `fzf` | Interactive folder browser in Wallpaper Picker |
| `networkmanager` (`nmcli`) | Wi-Fi status & Fuzzel Wi-Fi Menu |
| `bluez` & `bluez-utils` (`bluetoothctl`) | Bluetooth status & Fuzzel Bluetooth Menu |
| `wl-clipboard` (`wl-paste`, `wl-copy`) & `cliphist` | Clipboard history & screenshot copy |
| `grim`, `slurp`, `satty` | Screenshot capture, region selection, and annotation |
| `wf-recorder` | Screen recording toggle (MP4 output, optional audio) |
| `hypridle` | Idle daemon autostart |
| `hyprlock` | Minimalist screen locker (`SUPER + L` & Power Menu) |
| `uwsm` | Session app launcher used by `minimaldots.lua` autostart |
| `pavucontrol` | Volume control mixer |
| `nautilus` | File manager (`SUPER + E` and **Open Config**) |
| `libnotify` (`notify-send`) | Desktop notifications & low-battery warning |
| `xdg-utils` (`xdg-open`) | Opening links from plugin panels |
| `glib2` (`gsettings`) | GTK4/Libadwaita/Electron `color-scheme` sync |
| `libsixel` (`img2sixel`) | Fallback image previews when not using Kitty |

</details>

<details>
<summary><strong>Optional</strong> — extras and fallbacks</summary>

| Package / Command | Purpose |
| :--- | :--- |
| `muslimtify` (AUR) | CLI & daemon backend for the Muslimtify prayer times plugin |
| `hyprpaper` | Fallback wallpaper tool if `awww` is unavailable |
| `waybar` | Legacy backup bar config |

</details>

### Estimated Disk Usage

> **Total (MinimalDots + dependencies):** ~**1.0–1.5 GB** installed (~**255–415 MB** download) on Arch Linux (`x86_64`). The dotfiles repo itself is only **~3 MB** (`.config/` is < 1 MB).

| Layer | Approx. Download | Approx. Installed | Notes |
| :--- | :--- | :--- | :--- |
| **MinimalDots dotfiles** | ~3 MB | ~3 MB | Full repo incl. `asset/` & `.git/` (`.config/` itself is < 1 MB) |
| **Required packages** (+ `stow`) | ~150–250 MB | ~700–900 MB | Largest: `ttf-jetbrains-mono-nerd` (~232 MB), Qt6 for `quickshell` (~210+ MB), `kitty` (~82 MB), `hyprland` (~65 MB), `fish` (~19 MB), `matugen` (~11 MB), `stow` (~0.6 MB) |
| **Recommended packages** | ~100–150 MB | ~300–500 MB | Largest: `nautilus` + GTK4/Libadwaita deps, `networkmanager`, `bluez`, `pavucontrol`, screenshot/recording tools |
| **Optional packages** | ~5–15 MB | ~10–30 MB | `muslimtify` (AUR), `hyprpaper`, `waybar` |
| **Total (MinimalDots + deps)** | **~255–415 MB** | **~1.0–1.5 GB** | Less if Qt6/GTK4/Python are already installed |

*<sub>Info: On a completely fresh Arch Linux install (kernel + `base` + firmware), the full system plus MinimalDots totals roughly **~2.5–4.5 GB** (recommended free disk space: **≥ 10–15 GB** for pacman cache & user apps).</sub>*

---

## 10. Manual Setup (GNU Stow)

> **Prerequisite:** Make sure **GNU Stow** is installed (`sudo pacman -S --needed stow`), or already taken care of via **[ArchSetup](https://github.com/khidir0mmku/ArchSetup)**.

1. **Place the repo** at `~/dots/minimaldots` (recommended; scripts resolve through `~/.config/minimaldots/scripts/` regardless of repo path).
2. **Symlink configs into `$HOME` with GNU Stow**:

   ```bash
   # Dry-run (simulate without changing anything)
   cd ~/dots && stow -n -v minimaldots

   # Install symlinks into $HOME (~/.config/...)
   cd ~/dots && stow -v minimaldots

   # Uninstall symlinks (if needed later)
   cd ~/dots && stow -D minimaldots
   ```

   Root-level files (`README.md`, `install-deps.sh`, `install.sh`, `update.sh`, `LICENSE`, `asset/`, `.git`, `.gitignore`) are excluded automatically via [`.stow-local-ignore`](.stow-local-ignore).

   *(If Stow reports a conflict with an existing file such as `~/.config/hypr/hyprland.lua`, back up or move the existing file first. Also make sure `~/.config/hypr/hyprland.lua` calls `require("hypr.minimaldots")`.)*

3. **Mark scripts executable**:

   ```bash
   chmod +x ~/dots/minimaldots/.config/minimaldots/scripts/*.sh
   chmod +x ~/dots/minimaldots/.config/quickshell/minimaldots/plugins/muslimtify/scripts/*.sh
   ```

4. **Create a wallpaper folder** (searched in order: `~/Pictures/Wallpapers`, `~/Pictures/wallpapers`, `~/Wallpapers`, `~/Pictures`).
5. **Disable conflicting wallpaper daemons**:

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

## 11. Directory Structure

```text
minimaldots/
├── asset/
│   └── README.md
├── .stow-local-ignore
├── install.sh
├── install-deps.sh
├── migrate-to-stow.sh
├── update.sh
├── LICENSE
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
    │       ├── fastfetch-config.jsonc
    │       ├── fish-colors.fish
    │       ├── fuzzel-colors.ini
    │       ├── fuzzel.ini
    │       ├── hyprlock-colors.conf
    │       ├── kitty-colors.conf
    │       ├── quickshell-theme.qml
    │       ├── starship.toml
    │       └── waybar-colors.css
    ├── minimaldots/scripts/
    │   ├── bluetooth-menu.sh
    │   ├── brightness.sh
    │   ├── clipboard.sh
    │   ├── menu.sh
    │   ├── power-menu.sh
    │   ├── screen-record.sh
    │   ├── screenshot.sh
    │   ├── shortcuts.sh
    │   ├── theme-mode.sh
    │   ├── toggle-bar.sh
    │   ├── volume.sh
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

## 12. Architecture & Internals

- **Global Singleton (`Theme.qml`)**: Holds Matugen palette colors (`bg`, `surface`, `fg`, `muted`, `primary`, `danger`), shared surface styling (`barOpacity`, `barBgColor`, `hugThickness`, `hugRadius`), and layout/module settings loaded from and saved to `settings.json` via `FileView`.
  > **Important:** Whenever you change properties or logic in [Theme.qml](.config/quickshell/minimaldots/Theme.qml), mirror the same changes into [quickshell-theme.qml](.config/matugen/templates/quickshell-theme.qml) so Matugen doesn't overwrite them on the next wallpaper change.
- **3 `PanelWindow` Layers (`shell.qml`)**: `bar`, `hugWin` (`ScreenHug.qml`), and `notchWin` (`NotifNotch.qml`) all share `WlrLayershell.namespace: "quickshell"` so Hyprland applies a unified frosted-glass blur rule across every layer.
- **Matugen Pipeline (`.config/matugen/config.toml`)**: Generates outputs for Quickshell (`Theme.qml`), Fuzzel (`colors.ini`), Kitty (`colors.conf` + `post_hook = "pkill -USR1 kitty || true"` for live reload), Fish (`colors.fish`), Starship (`starship.toml`), Fastfetch (`config.jsonc`), and Hyprlock (`hyprlock-colors.conf`).
- **Bundled Plugin Root**: Plugins live inside `.config/quickshell/minimaldots/plugins/` so Quickshell's `qmlscanner` resolves imports cleanly inside the config root.
- **Installer & Updater Safety**:
  - `install.sh` resolves its own path dynamically (`BASH_SOURCE[0]`), safely unlinks legacy manual symlinks pointing into the repo, backs up conflicting non-repo files to `*.bak`, deploys via GNU Stow (`--restow`), and supports `--skip-deps`, `--links-only`, and `--dry-run`.
  - `migrate-to-stow.sh` wraps `install.sh --links-only` (or `--dry-run`) to give users migrating from older manual symlink installs a one-command upgrade path.
  - `update.sh` backs up runtime user files (`settings.json`, `Theme.qml`, and Matugen-generated colors), auto-stashes any local changes before running `git pull --ff-only`, restores user files afterward (dropping the temporary stash if only runtime files changed, or keeping it safely if other files were edited), migrates/restows symlinks, and cleanly restarts Quickshell and Hypridle with `nohup setsid`.

---

## 13. Troubleshooting

- **Quickshell fails with `Module path ... is outside of the config folder`**  
  Keep all plugins inside `.config/quickshell/minimaldots/plugins/`.
- **Quickshell warns about Qt version mismatch after a system upgrade**  
  Rebuild the `quickshell` package (e.g., `paru -S --rebuild quickshell`).
- **Need to recover custom edits after an update**  
  If you manually edited non-runtime files, `update.sh` saved them safely. Run `git stash list` to see the backup and `git stash show -p` to inspect it.
- **Validate scripts and plugin tests**
  ```bash
  bash -n install.sh migrate-to-stow.sh update.sh install-deps.sh .config/minimaldots/scripts/*.sh
  node .config/quickshell/minimaldots/plugins/muslimtify/test/model-test.js
  ```

---

## 14. Credits & License

### Credits

- **[Muslimtify](https://github.com/muslimtify-org/muslimtify-hyprsimple)** — Prayer times plugin bundled inside `.config/quickshell/minimaldots/plugins/muslimtify/` (kept under its own [LICENSE](.config/quickshell/minimaldots/plugins/muslimtify/LICENSE)).

### License

This project is licensed under the **MIT License** — see [LICENSE](LICENSE) for details.


-- ==========================================
-- MinimalDots Overrides (Hyprland 0.57.2 Lua)
-- ==========================================

-- 0. Environment variables (Cursor, Qt icon/theme sync, user local bin)
local home = os.getenv("HOME") or ""
local xdg_data_home = os.getenv("XDG_DATA_HOME") or (home ~= "" and (home .. "/.local/share") or "")

local function file_exists(path)
  if not (io and io.open) or not path or path == "" then
    return false
  end
  local f = io.open(path, "r")
  if f then
    f:close()
    return true
  end
  return false
end

local cursor_dirs = {}
local function add_cursor_dir(dir)
  if not dir or dir == "" then return end
  for _, existing in ipairs(cursor_dirs) do
    if existing == dir then return end
  end
  table.insert(cursor_dirs, dir)
end

if xdg_data_home ~= "" then add_cursor_dir(xdg_data_home .. "/icons") end
if home ~= "" then
  add_cursor_dir(home .. "/.local/share/icons")
  add_cursor_dir(home .. "/.icons")
end
add_cursor_dir("/usr/share/icons")

local function has_xcursor(theme)
  for _, root in ipairs(cursor_dirs) do
    local base = root .. "/" .. theme .. "/cursors/"
    if file_exists(base .. "left_ptr") or file_exists(base .. "default") then
      return true
    end
  end
  return false
end

local function has_hyprcursor(theme)
  for _, root in ipairs(cursor_dirs) do
    if file_exists(root .. "/" .. theme .. "/manifest.hl") then
      return true
    end
  end
  return false
end

if home ~= "" then
  local local_bin = home .. "/.local/bin"
  local cur_path = os.getenv("PATH") or ""
  if not string.find(":" .. cur_path .. ":", ":" .. local_bin .. ":", 1, true) then
    hl.env("PATH", local_bin .. ":" .. cur_path)
  end
end

-- Build XCURSOR_PATH including XDG user icon dir and legacy ~/.icons
local xcursor_parts = {}
local function add_xcursor_path(dir)
  if not dir or dir == "" then return end
  for _, existing in ipairs(xcursor_parts) do
    if existing == dir then return end
  end
  table.insert(xcursor_parts, dir)
end
for _, d in ipairs(cursor_dirs) do
  add_xcursor_path(d)
end
add_xcursor_path("/usr/share/pixmaps")
local existing_xcursor_path = os.getenv("XCURSOR_PATH") or ""
if existing_xcursor_path ~= "" then
  for entry in string.gmatch(existing_xcursor_path, "[^:]+") do
    add_xcursor_path(entry)
  end
end
hl.env("XCURSOR_PATH", table.concat(xcursor_parts, ":"))

local cursor_theme = "Bibata-Modern-Ice"
if has_xcursor(cursor_theme) then
  hl.env("XCURSOR_THEME", cursor_theme)
  hl.env("XCURSOR_SIZE", "24")
end
if has_hyprcursor(cursor_theme) then
  hl.env("HYPRCURSOR_THEME", cursor_theme)
  hl.env("HYPRCURSOR_SIZE", "24")
end

if (os.getenv("QT_QPA_PLATFORMTHEME") or "") == "" then
  hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
end

-- 1. Autostart Quickshell (MinimalDots bar), awww-daemon (wallpaper), & daemon dasar
hl.on("hyprland.start", function()
  hl.exec_cmd([[sh -c 'systemctl --user import-environment $(env | cut -d= -f1) 2>/dev/null || true; dbus-update-activation-environment --systemd --all 2>/dev/null || true; bash "$HOME/.config/minimaldots/scripts/apply-appearance.sh" --quiet']])
  hl.exec_cmd("qs -p ~/.config/quickshell/minimaldots")
  hl.exec_cmd([[sh -c 'awww-daemon & sleep 0.5; wp=$(cat ~/.local/state/minimaldots/current-wallpaper 2>/dev/null); [ -f "$wp" ] && awww img "$wp" --transition-type none']])
  hl.exec_cmd("uwsm app -- wl-paste --type text --watch cliphist store")
  hl.exec_cmd("uwsm app -- wl-paste --type image --watch cliphist store")
  hl.exec_cmd("uwsm app -- hypridle")
end)

-- 2. Keybinds (Fuzzel, Fileman, Window, Toggle Bar)
pcall(hl.unbind, "SUPER + A")
hl.bind("SUPER + A", hl.dsp.exec_cmd("fuzzel"))
hl.bind("SUPER + D", hl.dsp.exec_cmd("fuzzel"))
pcall(hl.unbind, "SUPER + E")
hl.bind("SUPER + E", hl.dsp.exec_cmd("fileman"))
pcall(hl.unbind, "SUPER + T")
hl.bind("SUPER + T", hl.dsp.exec_cmd("kitty"))
pcall(hl.unbind, "SUPER + Q")
hl.bind("SUPER + Q", hl.dsp.window.close())
pcall(hl.unbind, "SUPER + W")
hl.bind("SUPER + W", function()
  local win = hl.get_active_window()
  if not win then
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    return
  end
  if win[1] then win = win[1] end

  local was_floating = win.floating
  hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
  if was_floating then return end

  local mon = win.monitor or hl.get_active_monitor()
  if not mon then return end

  local scale = (mon.scale and mon.scale > 0) and mon.scale or 1.0
  local mw, mh = mon.width or 1920, mon.height or 1080
  local t = mon.transform or 0
  if t == 1 or t == 3 or t == 5 or t == 7 then
    mw, mh = mh, mw
  end

  local logical_w = mw / scale
  local logical_h = mh / scale
  local res = mon.reserved or {}
  local res_l = res[1] or res.left or 0
  local res_t = res[2] or res.top or 0
  local res_r = res[3] or res.right or 0
  local res_b = res[4] or res.bottom or 0

  local work_w = math.max(400, logical_w - res_l - res_r)
  local work_h = math.max(300, logical_h - res_t - res_b)

  local max_w = math.floor(work_w * 0.80)
  local max_h = math.floor(work_h * 0.80)

  local cur = hl.get_active_window()
  if cur and cur[1] then cur = cur[1] end
  if not cur then cur = win end

  local cur_w = (cur.size and (cur.size[1] or cur.size.x)) or 0
  local cur_h = (cur.size and (cur.size[2] or cur.size.y)) or 0

  if cur_w <= 0 or cur_h <= 0 or cur_w > max_w or cur_h > max_h then
    local target_w = cur_w > 0 and math.min(cur_w, max_w) or max_w
    local target_h = cur_h > 0 and math.min(cur_h, max_h) or max_h
    hl.dispatch(hl.dsp.window.resize({ x = target_w, y = target_h, relative = false }))
  end

  hl.dispatch(hl.dsp.window.center())
end)
pcall(hl.unbind, "SUPER + mouse:272")
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
pcall(hl.unbind, "SUPER + mouse:273")
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
pcall(hl.unbind, "SUPER + S")
hl.bind("SUPER + S", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/menu.sh"))
pcall(hl.unbind, "SUPER + slash")
hl.bind("SUPER + slash", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/shortcuts.sh"))
pcall(hl.unbind, "SUPER + L")
hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))
pcall(hl.unbind, "SUPER + V")
hl.bind("SUPER + V", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/clipboard.sh"))
pcall(hl.unbind, "SUPER + grave")
hl.bind("SUPER + grave", hl.dsp.submap("ws_teens"))
pcall(hl.unbind, "SUPER + SHIFT + grave")
hl.bind("SUPER + SHIFT + grave", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/workspace-jump.sh"))
pcall(hl.unbind, "SUPER + SHIFT + asciitilde")
hl.bind("SUPER + SHIFT + asciitilde", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/workspace-jump.sh"))
pcall(hl.unbind, "SUPER + CTRL + grave")
hl.bind("SUPER + CTRL + grave", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/workspace-jump.sh --move"))
pcall(hl.unbind, "SUPER + SHIFT + B")
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/toggle-bar.sh"))
pcall(hl.unbind, "Print")
hl.bind("Print", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/screenshot.sh"))
pcall(hl.unbind, "SHIFT + Print")
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/screen-record.sh"))

-- 2a. Pindah & move window ke workspace 1-10 (SUPER + 1-9/0 & SUPER + SHIFT + 1-9/0)
for i, key in ipairs({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }) do
  pcall(hl.unbind, "SUPER + " .. key)
  hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
  pcall(hl.unbind, "SUPER + SHIFT + " .. key)
  hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = true }))
end

-- 2b. Submap mode belasan cepat (SUPER + ` lalu 1-9/0 = WS 11-20, + SHIFT untuk pindah window)
hl.define_submap("ws_teens", function()
  local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }
  for i, key in ipairs(keys) do
    local ws = 10 + i
    hl.bind(key, function()
      hl.dispatch(hl.dsp.focus({ workspace = ws }))
      hl.dispatch(hl.dsp.submap("reset"))
    end)
    hl.bind("SHIFT + " .. key, function()
      hl.dispatch(hl.dsp.window.move({ workspace = ws, follow = true }))
      hl.dispatch(hl.dsp.submap("reset"))
    end)
  end
  hl.bind("Escape", hl.dsp.submap("reset"))
  hl.bind("grave", hl.dsp.submap("reset"))
end)

-- 2c. Tombol hardware: Volume, Mute, Brightness & Media
local media_flags = { locked = true, repeating = true }
local lock_only = { locked = true }

pcall(hl.unbind, "XF86AudioRaiseVolume")
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/volume.sh up"), media_flags)
pcall(hl.unbind, "XF86AudioLowerVolume")
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/volume.sh down"), media_flags)
pcall(hl.unbind, "XF86AudioMute")
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/volume.sh mute"), lock_only)
pcall(hl.unbind, "XF86AudioMicMute")
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/volume.sh mic-mute"), lock_only)

pcall(hl.unbind, "XF86MonBrightnessUp")
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/brightness.sh up"), media_flags)
pcall(hl.unbind, "XF86MonBrightnessDown")
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("bash " .. os.getenv("HOME") .. "/.config/minimaldots/scripts/brightness.sh down"), media_flags)

pcall(hl.unbind, "XF86AudioPlay")
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), lock_only)
pcall(hl.unbind, "XF86AudioPause")
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), lock_only)
pcall(hl.unbind, "XF86AudioNext")
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), lock_only)
pcall(hl.unbind, "XF86AudioPrev")
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), lock_only)

-- 3. Window rule untuk MinimalDots Settings & Script runner (floating di tengah)
hl.window_rule({ match = { title = "MinimalDots Settings" }, float = true })
hl.window_rule({ match = { title = "MinimalDots Settings" }, center = true })
hl.window_rule({ match = { title = "MinimalDots About" }, float = true })
hl.window_rule({ match = { title = "MinimalDots About" }, center = true })
hl.window_rule({ match = { title = "MinimalDots Script" }, float = true })
hl.window_rule({ match = { title = "MinimalDots Script" }, center = true })

-- 4. Layer rule blur kaca untuk Quickshell & Fuzzel, serta tanpa animasi untuk layer screenshot/freeze
hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, ignore_alpha = 0.1 })
hl.layer_rule({ match = { namespace = "fuzzel" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ match = { namespace = "fuzzel-screenshot" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({ match = { namespace = "selection" }, no_anim = true })
hl.layer_rule({ match = { namespace = "hyprpicker" }, no_anim = true })
hl.layer_rule({ match = { namespace = "wayfreeze" }, no_anim = true })

-- 5. Decoration blur (lightweight) & smooth fast workspace animations
hl.curve("smoothOut", {
  type = "bezier",
  points = { { 0.22, 1.0 }, { 0.36, 1.0 } },
})

hl.animation({
  leaf = "workspaces",
  enabled = true,
  speed = 3.2,
  bezier = "smoothOut",
  style = "slidefade 15%",
})
hl.animation({
  leaf = "workspacesIn",
  enabled = true,
  speed = 3.2,
  bezier = "smoothOut",
  style = "slidefade 15%",
})
hl.animation({
  leaf = "workspacesOut",
  enabled = true,
  speed = 2.8,
  bezier = "smoothOut",
  style = "slidefade 15%",
})

hl.config({
  general = {
    gaps_in = 4,          -- jarak antar window (default Hyprland: 5)
    gaps_out = 8,         -- jarak antara window dan pinggir layar (default Hyprland: 20)
    resize_on_border = true,
    extend_border_grab_area = 15,
    hover_icon_on_border = true,
  },
  animations = {
    enabled = true,
  },
  misc = {
    float_force_onscreen = true,
    new_float_force_onscreen = true,
    mouse_move_enables_dpms = true,
    key_press_enables_dpms = true,
  },
  decoration = {
    rounding = 10,
    active_opacity = 0.94,
    inactive_opacity = 0.88,
    blur = {
      enabled = true,
      size = 5,           -- sebelumnya 10 (jangkauan lebih lembut & rapi)
      passes = 2,         -- sebelumnya 3 (cukup buat efek kaca tipis & ringan)
      new_optimizations = true,
      xray = false,
      noise = 0.01,       -- tekstur kaca dikurangi biar lebih bersih
      contrast = 0.95,
      brightness = 0.95,  -- sedikit lebih terang biar teks tetap jelas
      ignore_opacity = true,
    },
    shadow = {
      enabled = true,
      range = 12,
      render_power = 3,
      color = "rgba(00000055)",
    },
  },
})

-- Hyprland Lua config entrypoint (MinimalDots).
-- See https://wiki.hypr.land/Configuring/Start/

local home = os.getenv("HOME") or ""
local hyprsimple = os.getenv("HYPRSIMPLE_PATH") or (home .. "/.local/share/hyprsimple")

package.path = home .. "/.config/?.lua;" .. hyprsimple .. "/?.lua;" .. package.path

-- Load safe base modules from hyprsimple, WITHOUT default.hypr.autostart
-- (autostart launches hyprsimple's Quickshell bar and hyprpaper, which conflict with MinimalDots).
require("default.hypr.env")
require("default.hypr.input")
require("default.hypr.looknfeel")
require("default.hypr.windows")
require("default.hypr.bindings")

local failed = {}

local function load_override(module)
  local ok, err = pcall(require, module)
  if not ok then
    local message = (tostring(err):gsub("'", ""):gsub("%s+", " "))
    failed[#failed + 1] = message
  end
end

-- Theme overlay loaded before MinimalDots overrides.
do
  local theme_path = home .. "/.config/hypr/theme-active.lua"
  local f = io.open(theme_path, "r")
  if f then
    f:close()
    dofile(theme_path)
  end
end

-- HyprMod managed settings (if present)
pcall(require, "hyprland-gui")

-- User overrides & MinimalDots config (loaded once, last so MinimalDots wins).
load_override("hypr.monitors")
load_override("hypr.bindings.applications")
load_override("hypr.looknfeel")
load_override("hypr.input")
load_override("hypr.windows")
load_override("hypr.autostart")
load_override("hypr.minimaldots")

if #failed > 0 then
  hl.on("hyprland.start", function()
    for _, message in ipairs(failed) do
      hl.exec_cmd(
        "notify-send -u critical 'MinimalDots: a config file did not load' "
          .. "'" .. message .. "'"
      )
    end
  end)
end

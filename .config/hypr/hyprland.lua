-- Hyprland Lua config entrypoint (MinimalDots).
-- See https://wiki.hypr.land/Configuring/Start/

local home = os.getenv("HOME") or ""
package.path = home .. "/.config/?.lua;" .. package.path

-- HyprMod managed settings (optional)
pcall(require, "hypr.hyprland-gui")
pcall(require, "hyprland-gui")

-- MinimalDots config
require("hypr.minimaldots")

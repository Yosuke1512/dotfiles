local wezterm = require "wezterm"
local act = wezterm.action

local module = {}

-- module.leader = { key="b", mods="CTRL", timeout_milliseconds=1000 }
--
-- module.keys = {
--     -- 分割
--     { key="|", mods="LEADER|SHIFT", action=act.SplitHorizontal { domain="CurrentPaneDomain" } },
--     { key="-", mods="LEADER", action=act.SplitVertical { domain="CurrentPaneDomain" } },
--
--     -- ペイン移動 ( vim 風)
--     { key="h", mods="LEADER", action=act.ActivatePaneDirection "Left" },
--     { key="j", mods="LEADER", action=act.ActivatePaneDirection "Down" },
--     { key="k", mods="LEADER", action=act.ActivatePaneDirection "Up" },
--     { key="l", mods="LEADER", action=act.ActivatePaneDirection "Right" },
-- }

return module

-- Workspace navigation.

local common = require("hyprland.common")

local mainMod = common.mainMod
local standard_workspaces = common.standard_workspaces

-- Next workspace up: the next existing one on this monitor, or a fresh one if we're on the last
local function ws_up_target()
  local current = hl.get_active_workspace()

  if current ~= nil and not current.special and current.windows > 0 and current.id < standard_workspaces then
    for _, w in ipairs(hl.get_workspaces()) do
      if not w.special and w.monitor == current.monitor and w.id > current.id then
        return "m+1"
      end
    end

    return current.id + 1
  end

  return "m+1"
end

hl.bind(mainMod .. " + J", hl.dsp.focus({ workspace = "m-1" }), { description = "Focus ws down" })
hl.bind(mainMod .. " + K", function()
  hl.dispatch(hl.dsp.focus({ workspace = ws_up_target() }))
end, { description = "Focus ws up" })

hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ workspace = "m-1" }), { description = "Move window ws down" })
hl.bind(mainMod .. " + SHIFT + K", function()
  hl.dispatch(hl.dsp.window.move({ workspace = ws_up_target() }))
end, { description = "Move window ws up" })

for i = 1, standard_workspaces do
  local key = i % standard_workspaces -- 10 maps to key 0
  hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Move to ws " .. key })
  hl.bind(
    mainMod .. " + SHIFT + " .. key,
    hl.dsp.window.move({ workspace = i, follow = false }),
    { description = "Move focused window to ws " .. key }
  )
end

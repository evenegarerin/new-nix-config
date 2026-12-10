local mainMod = require("hyprland.common").mainMod

local M = {}

-- Utility apps toggle over the current workspace on one shared special workspace
-- instead of getting a workspace of their own (see hyprland/launcher.lua).
local special_ws = "utils"

local utility_apps = {
  { exec = "gnome-calculator", class = [[^org\.gnome\.Calculator$]] },
  { exec = "gnome-text-editor", class = [[^org\.gnome\.TextEditor$]] },
  { exec = "devtoolbox", class = [[^me\.iepure\.devtoolbox$]] },
  { exec = "chromium", class = [[^chromium\-browser$]], size = { "monitor_w * 0.8", "monitor_h * 0.8" } },
  { exec = "localsend", class = [[^localsend\_app$]], size = { "monitor_w * 0.8", "monitor_h * 0.8" } },
  { exec = "pcmanfm", class = [[^pcmanfm$]], size = { "monitor_w * 0.8", "monitor_h * 0.8" } },
  {
    exec = "blueman-manager",
    class = [[^\.blueman\-manager\-wrapped$]],
    size = { "monitor_w * 0.8", "monitor_h * 0.8" },
  },
  { exec = "pcmanfm", class = [[^xdg\-desktop\-portal\-gtk$]], size = { "monitor_w * 0.8", "monitor_h * 0.8" } },
  { exec = "superfile", class = [[^superfile$]], size = { "monitor_h * 1.2", "monitor_h * 0.7" } },
  { exec = "vtop", class = [[^vtop$]], size = { "monitor_h * 0.7", "monitor_h * 0.6" } },
  { exec = "vimnm", class = [[^vimnm$]], size = { "monitor_h * 0.5", "monitor_h * 0.6" } },
  { exec = "hyprmod", class = [[^io\.github\.bluemancz\.hyprmod$]], size = { "monitor_w * 0.5", "monitor_h * 0.8" } },
  { exec = "rmpc", class = [[^rmpc$]], size = { "monitor_h * 0.7", "monitor_h * 0.6" } },
  { exec = "imv", class = [[^imv$]], size = { "monitor_w * 0.8", "monitor_h * 0.8" } },
  { exec = "wiremix", class = [[^wiremix$]], size = { "monitor_h * 0.7", "monitor_h * 0.6" } },
  { exec = "bluetui", class = [[^bluetui$]], size = { "monitor_h * 0.5", "monitor_h * 0.6" } },
  { exec = "typtea", class = [[^typtea$]], size = { "monitor_h * 0.8", "monitor_h * 0.6" } },
  { exec = "btop", class = [[^btop$]], size = { "monitor_h * 0.8", "monitor_h * 0.6" } },
  { exec = "-", class = [[^org.keepassxc.KeePassXC$]], size = "100% 100%" },
}

local function to_lua_pattern(re)
  return (re:gsub("\\(.)", "%%%1"))
end

function M.matches_utility_app(str)
  for _, app in ipairs(utility_apps) do
    if str:match(to_lua_pattern(app.class)) then
      return app
    end
  end
  return nil
end

-- utility windows are overlays wherever they end up
-- (index in the name, not app.exec: several entries share an exec, and a repeated
-- rule name silently replaces the earlier rule instead of adding a second one)
for i, app in ipairs(utility_apps) do
  hl.window_rule({
    name = "utility-" .. i .. "-" .. app.exec,
    match = { class = app.class },
    workspace = "special:" .. special_ws,
    float = true,
    size = app.size or "50% 50%",
    center = true,
  })
end

hl.window_rule({
  name = "utility-dim-unfocused",
  match = { workspace = "special:" .. special_ws },
  opacity = "1.0 0.0",
})

hl.bind(mainMod .. " + Y", hl.dsp.workspace.toggle_special(special_ws), { description = "Toggle special ws" })

hl.bind(mainMod .. " + SHIFT + Y", function()
  local w = hl.get_active_window()
  local ws = hl.get_active_workspace()
  local sws = hl.get_active_special_workspace()

  if w == nil then
    return
  end
  if ws == nil then
    return
  end

  if sws and sws.name == "special:" .. special_ws then
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = ws, follow = true }))
    hl.dispatch(hl.dsp.window.float({ window = w, action = "unset" }))
  else
    hl.dispatch(hl.dsp.window.float({ window = w, action = "set" }))
    hl.dispatch(hl.dsp.window.center({ window = w }))
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = "special:" .. special_ws }))
  end
end, { description = "Moves current window into/out of special ws" })

hl.on("window.open_early", function(w)
  if not w or not w.workspace or not w.class then
    return
  end
  if w.workspace.name ~= "special:" .. special_ws then
    return
  end
  if M.matches_utility_app(w.class) then
    local sws = hl.get_active_special_workspace()
    if not (sws and sws.name == "special:" .. special_ws) then
      hl.dispatch(hl.dsp.workspace.toggle_special(special_ws))
    end
    return
  end

  local ws = hl.get_active_workspace()
  if ws then
    hl.dispatch(hl.dsp.window.move({ window = w, workspace = ws }))
  end
end)

hl.on("window.close", function(w)
  if not w or not w.workspace or w.workspace.name ~= "special:" .. special_ws then
    return
  end
  local monitor = w.monitor
  if not monitor then
    return
  end
  hl.timer(function()
    local sws = monitor.active_special_workspace
    if sws and sws.name == "special:" .. special_ws then
      hl.dispatch(hl.dsp.workspace.toggle_special(special_ws))
    end
  end, { timeout = 1, type = "oneshot" })
end)

return M

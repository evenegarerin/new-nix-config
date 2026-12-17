hl.window_rule({
  name = "float-heldkeys",
  match = {
    class = "^local\\.heldkeys$",
  },
  float = true,
})

hl.window_rule({
  name = "hide-espanso-sync-tool",
  match = {
    class = "^Espanso\\.SyncTool$",
  },
  float = true,
  size = "1 1",
  move = "0 0",
  opacity = "0 override",
  no_anim = true,
  no_blur = true,
  no_shadow = true,
  border_size = 0,
})

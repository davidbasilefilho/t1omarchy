-- The screen of the agents: one Hyprland in a window of the person's session.
hl.config({
  animations = { enabled = false },
  misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
})
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1, bitdepth = 8 })
hl.on("hyprland.start", function() hl.exec_cmd("/tmp/screens/ready.sh") end)

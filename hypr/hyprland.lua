require("monitors")
require("env")
require("apps")
require("appearance")
require("input")
require("keybinds")
require("window_rules")
require("game")

hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo = false,
    },
    render = {
        cm_auto_hdr = 0,
    },
})

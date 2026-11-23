hl.config({
    general = {
        border_size = 3,
        layout = "dwindle",
    },
    decoration = {
        rounding = 7,
        blur = {
            enabled = true,
            size = 3,
            passes = 1,
        },
        shadow = {
            enabled = true,
            range = 4,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
})

hl.config(require("themes.active"))
require("animations")

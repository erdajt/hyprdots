hl.window_rule({
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

hl.window_rule({
    match = { class = "^(.*Emulator.*)$" },
    float = true,
    border_size = 0,
    center = true,
})

hl.window_rule({
    match = { class = "^(kitty)$" },
    no_screen_share = true,
})

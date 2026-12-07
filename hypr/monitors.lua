local primary = "desc:Dell Inc. AW2724HF"

hl.monitor({
    output = primary,
    mode = "1920x1080@360",
    position = "1920x0",
    scale = 1,
})

hl.monitor({
    output = "desc:Lenovo Group Limited R27fc-30",
    mode = "1920x1080@240",
    position = "0x0",
    scale = 1,
})

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.workspace_rule({ workspace = "1", monitor = primary, default = true })
hl.config({ cursor = { default_monitor = primary } })

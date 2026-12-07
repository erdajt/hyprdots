hl.monitor({
    output = "desc:Dell Inc. AW2724HF",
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

hl.workspace_rule({ workspace = "1", monitor = "desc:Dell Inc. AW2724HF", default = true })
hl.workspace_rule({ workspace = "2", monitor = "desc:Lenovo Group Limited R27fc-30", default = true })

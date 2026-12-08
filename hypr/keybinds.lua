local apps = require("apps")
local mod = "SUPER"

hl.bind(mod .. " + Q", hl.dsp.exec_cmd(apps.terminal))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(apps.file_manager))
hl.bind(mod .. " + SPACE", hl.dsp.global("quickshell:launcher"))
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd(apps.terminal .. " opacity -"))
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd(apps.terminal .. " opacity +"))
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + ALT + L", hl.dsp.exec_cmd("hyprlock"))

hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + I", hl.dsp.layout("togglesplit"))

for _, binding in ipairs({ { "H", "left" }, { "J", "down" }, { "K", "up" }, { "L", "right" } }) do
    local key, direction = binding[1], binding[2]
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end

for workspace = 1, 10 do
    local key = workspace % 10
    hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = workspace }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace, follow = true }))
end

hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic", follow = true }))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true, locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { repeating = true, locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 10%+"), { repeating = true, locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%-"), { repeating = true, locked = true })

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.bind(mod .. " + W", hl.dsp.global("quickshell:wallpapers"))
hl.bind(mod .. " + CTRL + V", hl.dsp.global("quickshell:clipboard"))
hl.bind(mod .. " + D", hl.dsp.exec_cmd("dunstctl close-all"))
hl.bind(mod .. " + ALT + D", hl.dsp.global("quickshell:dashboard"))

local screenshot = "$HOME/.config/hypr/scripts/grimblast/grimblast"
local screenshot_path = "~/P9/dump/screenshots/$(date +%Y%m%d_%H%M%S).png"
hl.bind(mod .. " + ALT + SHIFT + S", hl.dsp.exec_cmd(screenshot .. " save area " .. screenshot_path))
hl.bind(mod .. " + ALT + SHIFT + C", hl.dsp.exec_cmd(screenshot .. " save screen " .. screenshot_path))
hl.bind(mod .. " + ALT + S", hl.dsp.exec_cmd(screenshot .. " copy area"))

hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/bar.sh toggle"))
hl.bind(mod .. " + SHIFT + T", hl.dsp.global("quickshell:themes"))
hl.bind(mod .. " + G", hl.dsp.exec_cmd("~/.config/hypr/scripts/switches.sh game toggle"))

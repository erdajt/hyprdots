-- game mode: switches.sh leaves this flag and reloads, and nothing is animated, blurred or shadowed while it is there
local flag = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hyprdots-game")
if flag then
    flag:close()
    hl.config({
        animations = { enabled = false },
        decoration = { blur = { enabled = false }, shadow = { enabled = false } },
        -- a fullscreen game goes straight to the screen, past the compositor
        render = { direct_scanout = 2 },
    })
end

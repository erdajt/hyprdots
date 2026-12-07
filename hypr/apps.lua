hl.on("hyprland.start", function()
    hl.exec_cmd("~/.config/hypr/scripts/theme-toggle.sh --apply-current --no-menu")
    hl.exec_cmd("waybar")
    hl.exec_cmd("swayidle -w")
    hl.exec_cmd("wl-paste --watch cliphist store")
    -- the shell draws ascii on an 8x16 pixel grid, so it skips the session's Qt scaling
    hl.exec_cmd("command -v quickshell > /dev/null && QT_SCALE_FACTOR=1 QT_SCREEN_SCALE_FACTORS= quickshell -n -d")
end)

return {
    terminal = "bash $HOME/.config/hypr/scripts/terminal.sh",
    file_manager = "thunar",
    menu = "wofi --show drun --style $HOME/.config/wofi/themes/active.css",
}

hl.on("hyprland.start", function()
    hl.exec_cmd("~/.config/hypr/scripts/theme-toggle.sh --apply-current --no-menu")
    hl.exec_cmd("waybar")
    hl.exec_cmd("swayidle -w")
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

return {
    terminal = "bash $HOME/.config/hypr/scripts/terminal.sh",
    file_manager = "thunar",
    menu = "wofi --show drun --style $HOME/.config/wofi/themes/active.css",
}

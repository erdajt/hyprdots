pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The current theme's colors and wallpaper, read from the files the theme switcher writes.
Singleton {
    id: theme

    readonly property string hypr: Quickshell.env("HOME") + "/.config/hypr"
    readonly property string name: themeState.text().trim()
    readonly property var palettes: JSON.parse(paletteFile.text() || '{"roles": [], "themes": {}}')
    readonly property var colors: (palettes.themes[name] || Object.values(palettes.themes)[0] || []).map(color => "#" + color)
    readonly property string wallpaper: {
        const line = wallpaperState.text().split("\n").find(entry => entry.startsWith(name + "="));
        return line ? line.slice(name.length + 1) : "";
    }

    function color(role) {
        return colors[palettes.roles.indexOf(role)] || "#000000";
    }

    FileView {
        id: themeState
        path: theme.hypr + "/.theme-state"
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: paletteFile
        path: theme.hypr + "/themes/palettes.json"
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: wallpaperState
        path: theme.hypr + "/.wallpaper-state"
        watchChanges: true
        onFileChanged: reload()
    }
}

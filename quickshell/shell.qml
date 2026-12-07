import QtQuick
import Quickshell
import Quickshell.Hyprland

ShellRoot {
    readonly property var usage: Usage

    Wallpaper {}

    LazyLoader {
        id: launcher
        active: false

        Launcher {
            onDismissed: launcher.active = false
        }
    }

    GlobalShortcut {
        name: "launcher"
        description: "Open the launcher"
        onPressed: launcher.active = !launcher.active
    }
}

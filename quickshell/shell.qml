import QtQuick
import Quickshell
import Quickshell.Hyprland

ShellRoot {
    readonly property var usage: Usage

    Wallpaper {}

    Variants {
        model: [
            { name: "launcher", description: "Open the launcher", component: launcher },
            { name: "wallpapers", description: "Pick a wallpaper", component: wallpapers },
            { name: "themes", description: "Pick a theme", component: themes }
        ]

        Scope {
            required property var modelData

            LazyLoader {
                id: loader
                active: false
                component: modelData.component
            }

            Connections {
                target: loader.item
                function onDismissed() {
                    loader.active = false;
                }
            }

            GlobalShortcut {
                name: modelData.name
                description: modelData.description
                onPressed: loader.active = !loader.active
            }
        }
    }

    Component {
        id: launcher
        Launcher {}
    }

    Component {
        id: wallpapers
        WallpaperPicker {}
    }

    Component {
        id: themes
        ThemePicker {}
    }
}

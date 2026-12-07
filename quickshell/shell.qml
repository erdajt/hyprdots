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
            { name: "themes", description: "Pick a theme", component: themes, shown: false },
            { name: "dashboard", description: "Show the dashboard", component: dashboard, shown: true }
        ]

        Scope {
            required property var modelData

            PersistentProperties {
                id: state
                reloadableId: modelData.name
                property bool shown: modelData.shown || false
            }

            LazyLoader {
                id: loader
                active: state.shown
                component: modelData.component
            }

            Connections {
                target: loader.item
                function onDismissed() {
                    state.shown = false;
                }
            }

            GlobalShortcut {
                name: modelData.name
                description: modelData.description
                onPressed: state.shown = !state.shown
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

    Component {
        id: dashboard
        Dashboard {}
    }
}

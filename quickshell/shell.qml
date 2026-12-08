import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    readonly property var usage: Usage

    Wallpaper {}

    FileView {
        id: barState
        path: Quickshell.env("HOME") + "/.config/hypr/.bar-state"
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property bool waybar: barState.text().trim() !== "off"

    // a backdrop maps above an animated wallpaper only when it maps later, so it remaps after every wallpaper change
    property int backdropGeneration: 0

    Connections {
        target: Theme
        function onWallpaperChanged() {
            remap.restart();
        }
    }

    Timer {
        id: remap
        interval: 1000
        onTriggered: backdropGeneration++
    }

    IdleMonitor {
        id: idle
        timeout: 300
    }

    Variants {
        model: waybar ? Quickshell.screens.map(screen => ({ screen, generation: backdropGeneration })) : []

        BarBackdrop {
            running: !idle.isIdle
        }
    }

    Variants {
        model: [
            { name: "launcher", description: "Open the launcher", component: launcher },
            { name: "wallpapers", description: "Pick a wallpaper", component: wallpapers },
            { name: "clipboard", description: "Paste from the clipboard history", component: clipboard },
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
        id: clipboard
        ClipboardPicker {}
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

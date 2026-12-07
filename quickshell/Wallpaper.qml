import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Animates the wallpaper over the still that swaybg shows. Nothing is drawn for a still wallpaper.
Scope {
    id: wallpaper

    readonly property string path: Theme.wallpaper
    readonly property bool ascii: path.endsWith(".ascii.json")
    readonly property bool animated: ascii || /\.(gif|webp)$/i.test(path)

    IdleMonitor {
        id: idle
        timeout: 300
    }

    FileView {
        id: metaFile
        path: wallpaper.ascii ? wallpaper.path : ""
        watchChanges: true
        onFileChanged: reload()
    }

    Variants {
        model: wallpaper.animated ? Quickshell.screens : []

        PanelWindow {
            required property var modelData

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: Theme.color("base")
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "hyprdots-wallpaper"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Loader {
                anchors.centerIn: parent
                active: wallpaper.ascii && metaFile.loaded
                sourceComponent: AsciiCanvas {
                    source: "file://" + wallpaper.path
                    meta: JSON.parse(metaFile.text())
                    palette: Theme.colors
                    running: !idle.isIdle
                }
            }

            AnimatedImage {
                anchors.fill: parent
                visible: !wallpaper.ascii
                source: wallpaper.ascii ? "" : "file://" + wallpaper.path
                fillMode: Image.PreserveAspectCrop
                playing: !idle.isIdle
                cache: false
            }
        }
    }
}

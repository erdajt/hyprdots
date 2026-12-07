import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The animated lain face under waybar, which draws itself over it at 90%. It stops under a fullscreen window on its screen.
PanelWindow {
    id: backdrop

    required property var modelData
    property bool running: true
    readonly property var workspace: Hyprland.monitorFor(modelData.screen)?.activeWorkspace ?? null

    screen: modelData.screen
    anchors { top: true; left: true; right: true }
    implicitHeight: 32
    exclusionMode: ExclusionMode.Ignore
    color: Theme.color("base")
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "hyprdots-bar-backdrop"

    AsciiCanvas {
        anchors.centerIn: parent
        source: "file://" + Quickshell.env("HOME") + "/Wallpapers/dynamic/lain-face.ascii.json"
        palette: Theme.colors
        running: backdrop.running && !(backdrop.workspace?.hasFullscreen ?? false)
    }
}

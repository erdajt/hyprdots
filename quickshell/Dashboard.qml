import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Widgets over the desktop. Each file in widgets/ is one widget, so leaving a file out removes it:
// main-* files stack in the wide column, side-* files in the narrow one, in name order.
PanelWindow {
    id: dashboard

    signal dismissed

    screen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region { item: columns }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "hyprdots-dashboard"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "workspace" || event.name === "openwindow")
                dashboard.dismissed();
        }
    }

    Row {
        id: columns

        anchors.centerIn: parent
        spacing: 20

        Repeater {
            model: ["main-*.qml", "side-*.qml"]

            Column {
                required property string modelData
                spacing: 20

                Repeater {
                    model: FolderListModel {
                        folder: Qt.resolvedUrl("widgets")
                        nameFilters: [modelData]
                        showDirs: false
                        sortField: FolderListModel.Name
                    }

                    Loader {
                        required property url fileUrl
                        source: fileUrl
                    }
                }
            }
        }
    }

    Text {
        anchors { horizontalCenter: parent.horizontalCenter; top: columns.bottom; topMargin: 14 }
        text: "close the world, open the next"
        color: Theme.color("muted")
        font { family: "CaskaydiaCove Nerd Font Mono"; pixelSize: 13 }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// Seconds each app class has been focused while you were at the computer. Only class names are kept.
Singleton {
    id: usage

    readonly property string folder: Quickshell.env("HOME") + "/.local/state/hyprdots"
    property var seconds: ({})
    property string focused: ""
    property bool dirty: false

    function boost(entry) {
        const time = seconds[entry.startupClass] || seconds[entry.id] || seconds[entry.id.toLowerCase()] || 0;
        return time > 0 ? Math.min(30, Math.log2(1 + time / 60) * 3) : 0;
    }

    Component.onCompleted: Quickshell.execDetached(["install", "-d", "-m", "700", folder])

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activewindow")
                usage.focused = event.data.split(",")[0];
        }
    }

    IdleMonitor {
        id: idle
        timeout: 60
    }

    FileView {
        id: file
        path: usage.folder + "/usage.json"
        onLoaded: {
            try {
                usage.seconds = JSON.parse(text());
            } catch (error) {
                console.warn("Starting app usage over, could not read", path, error);
            }
        }
        onSaveFailed: error => console.warn("Could not save app usage:", FileViewError.toString(error))
    }

    Timer {
        interval: 10000
        repeat: true
        running: usage.focused !== "" && !idle.isIdle
        onTriggered: {
            usage.seconds[usage.focused] = (usage.seconds[usage.focused] || 0) + 10;
            usage.dirty = true;
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: usage.dirty
        onTriggered: {
            usage.dirty = false;
            file.setText(JSON.stringify(usage.seconds));
            usage.secondsChanged();
        }
    }
}

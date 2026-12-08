pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The switches hypr/scripts/switches.sh sets: focus, keep on and game. It writes all three to a file on every change, so nothing here polls.
Singleton {
    id: switches

    readonly property string file: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hyprdots-switches"
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/switches.sh"
    property bool focus: false
    property bool keepOn: false
    property bool game: false

    function flip(name, on) {
        Quickshell.execDetached([script, name, on ? "on" : "off"]);
    }

    Process {
        running: true
        command: [switches.script, "sync"]
        onExited: state.path = switches.file
    }

    FileView {
        id: state
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const words = text().trim();
            // the script empties the file a moment before it writes, and the write is reported too
            if (words === "")
                return;
            const on = words.split(" ");
            if (on.length !== 3 || on.some(word => word !== "on" && word !== "off")) {
                console.warn("Could not read the switches:", words);
                return;
            }
            [switches.focus, switches.keepOn, switches.game] = on.map(word => word === "on");
        }
    }
}

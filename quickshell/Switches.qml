pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The switches hypr/scripts/switches.sh sets: focus, keep on and game. It touches a file on every change, so nothing here polls.
Singleton {
    id: switches

    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/switches.sh"
    property bool focus: false
    property bool keepOn: false
    property bool game: false

    function flip(name, on) {
        Quickshell.execDetached([script, name, on ? "on" : "off"]);
    }

    Process {
        id: state
        command: ["sh", "-c", "for name in focus keep-on game; do \"$0\" \"$name\"; done", switches.script]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const on = text.trim().split("\n").map(line => JSON.parse(line).class === "on");
                    [switches.focus, switches.keepOn, switches.game] = on;
                } catch (error) {
                    console.warn("Could not read the switches:", error);
                }
            }
        }
    }

    Process {
        running: true
        command: ["touch", switches.run + "/hyprdots-switches"]
        onExited: {
            changed.path = switches.run + "/hyprdots-switches";
            state.running = true;
        }
    }

    FileView {
        id: changed
        watchChanges: true
        onFileChanged: state.running = true
    }
}

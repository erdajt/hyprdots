import QtQuick
import Quickshell
import Quickshell.Io
import qs

// focus silences notifications, which still land in the history. keep on stops the idle lock.
Card {
    id: card

    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string switches: Quickshell.env("HOME") + "/.config/hypr/scripts/switches.sh"
    property bool silent: false
    property bool keepOn: false

    function check() {
        paused.running = true;
        flag.running = true;
    }

    function flip(name, on) {
        Quickshell.execDetached([switches, name, on ? "on" : "off"]);
    }

    title: "signal"
    tag: "[ layer 11 ]"

    Process {
        id: paused
        running: true
        command: ["dunstctl", "is-paused"]
        stdout: StdioCollector {
            onStreamFinished: card.silent = text.trim() === "true"
        }
    }

    Process {
        id: flag
        running: true
        command: ["test", "-e", card.run + "/hyprdots-keep-on"]
        onExited: code => card.keepOn = code === 0
    }

    // switches.sh touches this whenever the bar or this card sets a switch, so the card follows without polling
    Process {
        running: true
        command: ["touch", card.run + "/hyprdots-switches"]
        onExited: changed.path = card.run + "/hyprdots-switches"
    }

    FileView {
        id: changed
        watchChanges: true
        onFileChanged: card.check()
    }

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: [
                { name: "focus", detail: "no one can reach you. messages wait in the history", on: card.silent, flip: () => card.flip("focus", !card.silent) },
                { name: "keep on", detail: "never lock when idle. otherwise after 30 minutes", on: card.keepOn, flip: () => card.flip("keep-on", !card.keepOn) }
            ]

            Rectangle {
                id: row

                required property var modelData

                width: parent.width
                height: 44
                radius: 4
                color: click.containsMouse ? Theme.color("overlay") : "transparent"

                Text {
                    id: name
                    x: 8
                    y: 6
                    text: row.modelData.name
                    color: row.modelData.on ? Theme.color("text") : Theme.color("subtle")
                    font: card.mono
                }

                Text {
                    anchors { left: name.left; top: name.bottom; topMargin: 2 }
                    text: row.modelData.detail
                    color: Theme.color("muted")
                    font { family: card.mono.family; pixelSize: 11 }
                }

                Text {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: row.modelData.on ? "[ ■ on ]" : "[ off □ ]"
                    color: row.modelData.on ? Theme.color("foam") : Theme.color("muted")
                    font: card.mono
                }

                MouseArea {
                    id: click
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.modelData.flip()
                }
            }
        }
    }
}

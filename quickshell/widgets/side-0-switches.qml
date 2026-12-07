import QtQuick
import Quickshell
import Quickshell.Io
import qs

// focus silences notifications, which still land in the history. keep on stops the idle lock.
Card {
    id: card

    readonly property string keepOnFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hyprdots-keep-on"
    property bool silent: false
    property bool keepOn: false

    function setSilent(on) {
        silent = on;
        // turning focus off dismisses what arrived meanwhile straight into the history instead of popping it up
        Quickshell.execDetached(["sh", "-c", on ? "dunstctl set-paused true" : "dunstctl set-paused false && dunstctl close-all"]);
    }

    function setKeepOn(on) {
        keepOn = on;
        Quickshell.execDetached(on ? ["touch", keepOnFile] : ["rm", "-f", keepOnFile]);
    }

    title: "signal"
    tag: "[ layer 11 ]"

    Process {
        running: true
        command: ["dunstctl", "is-paused"]
        stdout: StdioCollector {
            onStreamFinished: card.silent = text.trim() === "true"
        }
    }

    Process {
        running: true
        command: ["test", "-e", card.keepOnFile]
        onExited: code => card.keepOn = code === 0
    }

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: [
                { name: "focus", detail: "no one can reach you. messages wait in the history", on: card.silent, flip: () => card.setSilent(!card.silent) },
                { name: "keep on", detail: "never lock when idle. otherwise after 30 minutes", on: card.keepOn, flip: () => card.setKeepOn(!card.keepOn) }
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

import QtQuick
import Quickshell
import qs

// focus silences notifications, which still land in the history. keep on stops the idle lock. game stops every animation.
Card {
    id: card

    title: "signal"
    tag: "[ layer 11 ]"

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: [
                { key: "focus", name: "focus", detail: "no one can reach you. messages wait in the history", on: Switches.focus },
                { key: "keep-on", name: "keep on", detail: "never lock when idle. otherwise after 30 minutes", on: Switches.keepOn },
                { key: "game", name: "game", detail: "no animations, blur or shadows. everything for the frame rate", on: Switches.game }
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
                    onClicked: Switches.flip(row.modelData.key, !row.modelData.on)
                }
            }
        }
    }
}

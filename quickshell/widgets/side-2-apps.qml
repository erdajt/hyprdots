import QtQuick
import Quickshell
import qs

// The apps you spend the most time in. Click one to open it.
Card {
    id: card

    readonly property var ranked: DesktopEntries.applications.values.length >= 0 && Object.entries(Usage.seconds)
        .sort((a, b) => b[1] - a[1])
        .slice(0, 6)
        .map(([name, seconds]) => ({ name, seconds, entry: DesktopEntries.byId(name) || DesktopEntries.heuristicLookup(name) }))

    function duration(seconds) {
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds % 3600 / 60);
        return hours > 0 ? `${hours}h ${String(minutes).padStart(2, "0")}m` : `${minutes}m`;
    }

    title: "where you spend yourself"
    tag: "[ layer 06 ]"

    Text {
        visible: card.ranked.length === 0
        text: "nothing yet. use the computer."
        color: Theme.color("muted")
        font: card.mono
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: card.ranked

            Rectangle {
                id: row

                required property var modelData
                required property int index

                width: parent.width
                height: 34
                radius: 4
                color: click.containsMouse ? Theme.color("overlay") : "transparent"

                Image {
                    id: picture
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    sourceSize { width: 22; height: 22 }
                    source: row.modelData.entry ? Quickshell.iconPath(row.modelData.entry.icon, true) : ""
                }

                Text {
                    anchors { left: picture.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 130
                    elide: Text.ElideRight
                    text: row.modelData.entry ? row.modelData.entry.name : row.modelData.name
                    color: Theme.color("text")
                    font: card.mono
                }

                Text {
                    x: 172
                    anchors.verticalCenter: parent.verticalCenter
                    text: "█".repeat(Math.max(1, Math.round(row.modelData.seconds / card.ranked[0].seconds * 16)))
                    color: row.index === 0 ? Theme.color("rose") : Theme.color("highlight_high")
                    font: card.mono
                }

                Text {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: card.duration(row.modelData.seconds)
                    color: Theme.color("subtle")
                    font: card.mono
                }

                MouseArea {
                    id: click
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: row.modelData.entry ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (row.modelData.entry)
                            Session.spawn(["gtk-launch", row.modelData.entry.id]);
                    }
                }
            }
        }
    }
}

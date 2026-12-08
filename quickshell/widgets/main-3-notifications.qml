import QtQuick
import Quickshell
import Quickshell.Io
import qs

// The latest five of the ten notifications dunst keeps. Hover one to discard it or everything from its app.
Card {
    id: card

    property var entries: []
    property string seen: ""

    function dunst(args) {
        Quickshell.execDetached(["dunstctl"].concat(args));
        soon.restart();
    }

    function icon(entry) {
        if (entry.icon)
            return "file://" + entry.icon;
        const app = DesktopEntries.heuristicLookup(entry.app);
        return Quickshell.iconPath(app ? app.icon : entry.app.toLowerCase(), true);
    }

    title: "messages from the wired"
    tag: "[ layer 04 ]"
    span: 2

    Process {
        id: history
        running: true
        command: ["dunstctl", "history"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === card.seen)
                    return;
                card.seen = text;
                try {
                    card.entries = JSON.parse(text).data[0].map(entry => ({
                        id: entry.id.data,
                        app: entry.appname.data,
                        summary: entry.summary.data,
                        body: entry.body.data,
                        icon: entry.icon_path.data
                    }));
                } catch (error) {
                    console.warn("Could not read the dunst history:", error);
                }
            }
        }
    }

    // dunst says when a notification leaves the screen or the history, so nothing polls
    Process {
        running: true
        command: ["gdbus", "monitor", "--session", "--dest", "org.freedesktop.Notifications", "--object-path", "/org/freedesktop/Notifications"]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("/org/freedesktop/Notifications:"))
                    soon.restart();
            }
        }
        onExited: code => console.warn("Stopped listening to dunst, the notifications will not update:", code)
    }

    Timer {
        id: soon
        interval: 150
        onTriggered: history.running = true
    }

    Text {
        anchors { right: parent.right; rightMargin: 110 }
        y: -30
        visible: card.entries.length > 0
        text: "discard all"
        color: discardAll.containsMouse ? Theme.color("love") : Theme.color("muted")
        font: card.mono

        MouseArea {
            id: discardAll
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.dunst(["history-clear"])
        }
    }

    Text {
        visible: card.entries.length === 0
        text: "no one is talking. the wired is quiet."
        color: Theme.color("muted")
        font: card.mono
    }

    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: card.entries.slice(0, 5)

            Rectangle {
                id: row

                required property var modelData

                width: parent.width
                height: 52
                radius: 4
                color: hover.hovered ? Theme.color("overlay") : "transparent"

                HoverHandler {
                    id: hover
                }

                Image {
                    id: picture
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    sourceSize { width: 32; height: 32 }
                    fillMode: Image.PreserveAspectCrop
                    source: card.icon(row.modelData)
                    asynchronous: true
                }

                Text {
                    id: app
                    anchors { left: picture.right; leftMargin: 12 }
                    y: 7
                    text: row.modelData.app
                    color: Theme.color("iris")
                    font { family: card.mono.family; pixelSize: 12 }
                }

                Text {
                    anchors { left: app.right; leftMargin: 10; right: actions.left; rightMargin: 10; baseline: app.baseline }
                    text: row.modelData.summary
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.color("text")
                    font: card.mono
                }

                Text {
                    anchors { left: app.left; right: actions.left; rightMargin: 10; top: app.bottom; topMargin: 3 }
                    text: row.modelData.body.replace(/<[^>]*>/g, "").replace(/\s+/g, " ")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.color("subtle")
                    font { family: card.mono.family; pixelSize: 12 }
                }

                Row {
                    id: actions
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    spacing: 14
                    visible: hover.hovered

                    Repeater {
                        model: [
                            { label: "mute " + row.modelData.app, action: () => card.entries.filter(entry => entry.app === row.modelData.app).forEach(entry => card.dunst(["history-rm", String(entry.id)])) },
                            { label: "discard", action: () => card.dunst(["history-rm", String(row.modelData.id)]) }
                        ]

                        Text {
                            required property var modelData
                            text: modelData.label
                            color: button.containsMouse ? Theme.color("love") : Theme.color("muted")
                            font { family: card.mono.family; pixelSize: 12 }

                            MouseArea {
                                id: button
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.modelData.action()
                            }
                        }
                    }
                }
            }
        }
    }
}

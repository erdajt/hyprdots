import QtQuick

// The frame every dashboard widget sits in. A span of 2 is twice as wide.
Rectangle {
    id: card

    required property string title
    property string tag: ""
    property int span: 1
    default property alias content: body.data
    readonly property font mono: Qt.font({ family: "CaskaydiaCove Nerd Font Mono", pixelSize: 14 })

    width: span * 480 + (span - 1) * 20
    height: body.y + body.height + 18
    color: Qt.alpha(Theme.color("base"), 0.95)
    border.color: Theme.color("highlight_med")
    radius: 6

    Text {
        x: 16
        y: 12
        text: card.title
        color: Theme.color("subtle")
        font: card.mono
    }

    Text {
        anchors { right: parent.right; rightMargin: 16 }
        y: 12
        text: card.tag
        color: Theme.color("love")
        font: card.mono
    }

    Item {
        id: body
        x: 16
        y: 42
        width: card.width - 32
        height: childrenRect.height
    }
}

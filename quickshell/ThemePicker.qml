import QtQuick

// Switches the theme of the whole desktop.
Picker {
    id: themes

    title: "lain :: change who you are"
    tag: "[ layer 05 ]"
    items: Object.keys(Theme.palettes.themes).map(name => ({
        key: name,
        name: name,
        badge: name === Theme.name ? "● current" : "",
        colors: Theme.palettes.themes[name].map(color => "#" + color)
    }))

    Component.onCompleted: Qt.callLater(() => move(items.findIndex(item => item.key === Theme.name)))

    preview: Grid {
        readonly property var colors: themes.current ? themes.current.colors : []
        columns: 4
        spacing: 8

        Repeater {
            model: parent.colors

            Rectangle {
                required property string modelData
                required property int index
                width: 104
                height: 64
                radius: 4
                color: modelData
                border.color: Theme.color("highlight_med")

                Text {
                    anchors { left: parent.left; bottom: parent.bottom; margins: 6 }
                    text: Theme.palettes.roles[parent.index]
                    color: parent.index === 0 || parent.index > 8 && parent.index < 13 ? "#e0def4" : "#191724"
                    font { family: "CaskaydiaCove Nerd Font Mono"; pixelSize: 11 }
                }
            }
        }
    }

    onChosen: picks => {
        Session.script("theme-toggle.sh", ["--theme", picks[0].key]);
        dismissed();
    }
}

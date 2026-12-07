import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// A full-screen list over an animated ascii picture, driven like vim: it opens in insert mode to search,
// Esc gives normal mode (j/k, gg/G, ctrl-d/u, / or i to search, v to mark), Enter or l picks, Esc again closes.
PanelWindow {
    id: picker

    required property string title
    required property string tag
    required property var items
    property string backdrop: Quickshell.env("HOME") + "/Wallpapers/dynamic/lain-room.ascii.json"
    property bool multiple: false
    property Component preview: null
    property string mode: "insert"
    property string query: ""
    property var marked: ({})
    readonly property var shown: filter(items, query)
    readonly property var current: shown[list.currentIndex] || null

    signal chosen(var picks)
    signal dismissed

    function score(text, query) {
        const haystack = text.toLowerCase();
        const needle = query.toLowerCase();
        const at = haystack.indexOf(needle);
        if (at === 0)
            return 100;
        if (at > 0)
            return /\W/.test(haystack[at - 1]) ? 80 : 60;
        let from = -1, total = 0;
        for (const char of needle) {
            const found = haystack.indexOf(char, from + 1);
            if (found < 0)
                return 0;
            total += found === from + 1 || found === 0 || /\W/.test(haystack[found - 1]) ? 3 : 1;
            from = found;
        }
        return total * 20 / needle.length;
    }

    function filter(items, query) {
        if (!query)
            return items;
        return items.map(item => ({ item, score: score(item.name, query) + ((item.detail || "").toLowerCase().includes(query.toLowerCase()) ? 20 : 0) }))
            .filter(entry => entry.score >= 20)
            .sort((a, b) => b.score + (b.item.boost || 0) - a.score - (a.item.boost || 0))
            .map(entry => entry.item);
    }

    function pick() {
        const picks = items.filter(item => marked[item.key]);
        if (picks.length === 0 && current)
            picks.push(current);
        if (picks.length > 0)
            chosen(picks);
    }

    function mark() {
        if (!multiple || !current)
            return;
        const next = Object.assign({}, marked);
        if (next[current.key])
            delete next[current.key];
        else
            next[current.key] = true;
        marked = next;
        list.incrementCurrentIndex();
    }

    function move(step) {
        list.currentIndex = Math.max(0, Math.min(shown.length - 1, list.currentIndex + step));
    }

    screen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.color("base")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprdots-picker"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    FileView {
        id: backdropMeta
        path: picker.backdrop
    }

    Loader {
        anchors.centerIn: parent
        active: backdropMeta.loaded
        sourceComponent: AsciiCanvas {
            source: "file://" + picker.backdrop
            meta: JSON.parse(backdropMeta.text())
            palette: Theme.colors
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.color("base")
        opacity: 0.55
    }

    Rectangle {
        id: box

        anchors.centerIn: parent
        width: picker.preview ? 1240 : 760
        height: 600
        color: Qt.alpha(Theme.color("base"), 0.94)
        border.color: Theme.color("iris")
        border.width: 1
        radius: 6

        Text {
            id: heading
            x: 20; y: 14
            text: picker.title
            color: Theme.color("subtle")
            font { family: "CaskaydiaCove Nerd Font Mono"; pixelSize: 15 }
        }

        Text {
            anchors { right: parent.right; rightMargin: 20; top: heading.top }
            text: picker.tag
            color: Theme.color("love")
            font: heading.font
        }

        Rectangle {
            id: search

            x: 20; y: 48
            width: list.width
            height: 36
            color: Theme.color("surface")
            border.color: picker.mode === "insert" ? Theme.color("rose") : Theme.color("highlight_med")
            radius: 4

            Text {
                id: prompt
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: ">"
                color: Theme.color("rose")
                font { family: heading.font.family; pixelSize: 17 }
            }

            TextInput {
                id: input

                anchors { left: prompt.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                color: Theme.color("text")
                selectionColor: Theme.color("highlight_med")
                font: prompt.font
                focus: picker.mode === "insert"
                readOnly: picker.mode !== "insert"
                cursorVisible: picker.mode === "insert"
                onTextChanged: {
                    picker.query = text;
                    list.currentIndex = 0;
                }

                Text {
                    visible: !input.text
                    text: "type to search the wired"
                    color: Theme.color("muted")
                    font: input.font
                }
            }
        }

        ListView {
            id: list

            x: 20; y: 96
            width: 720
            height: parent.height - y - 48
            clip: true
            model: picker.shown
            highlightMoveDuration: 80
            keyNavigationEnabled: false
            boundsBehavior: Flickable.StopAtBounds

            highlight: Rectangle {
                color: Theme.color("overlay")
                border.color: Qt.alpha(Theme.color("iris"), 0.6)
                radius: 4
            }

            delegate: Item {
                required property var modelData
                required property int index

                width: list.width
                height: 44

                Text {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    visible: picker.multiple
                    text: picker.marked[modelData.key] ? "●" : "○"
                    color: picker.marked[modelData.key] ? Theme.color("gold") : Theme.color("highlight_high")
                    font { family: heading.font.family; pixelSize: 14 }
                }

                Image {
                    id: icon
                    x: picker.multiple ? 30 : 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 28
                    sourceSize { width: 28; height: 28 }
                    source: modelData.icon || ""
                    asynchronous: true
                    visible: status === Image.Ready
                }

                Text {
                    id: name
                    anchors { left: icon.right; leftMargin: 14; verticalCenter: parent.verticalCenter; verticalCenterOffset: modelData.detail ? -8 : 0 }
                    text: modelData.name
                    color: index === list.currentIndex ? Theme.color("text") : Theme.color("subtle")
                    font { family: heading.font.family; pixelSize: 15 }
                }

                Text {
                    anchors { left: name.left; top: name.bottom; right: parent.right; rightMargin: 12 }
                    text: modelData.detail || ""
                    color: Theme.color("muted")
                    elide: Text.ElideRight
                    font { family: heading.font.family; pixelSize: 12 }
                }

                Text {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: modelData.badge || ""
                    color: Theme.color("foam")
                    font { family: heading.font.family; pixelSize: 12 }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: list.currentIndex = index
                    onDoubleClicked: picker.pick()
                }
            }
        }

        Loader {
            anchors { left: list.right; leftMargin: 20; right: parent.right; rightMargin: 20; top: list.top; bottom: list.bottom }
            active: picker.preview !== null && picker.current !== null
            sourceComponent: picker.preview
        }

        Text {
            x: 20
            anchors { bottom: parent.bottom; bottomMargin: 14 }
            text: "-- " + picker.mode.toUpperCase() + " --"
            color: picker.mode === "insert" ? Theme.color("rose") : picker.mode === "visual" ? Theme.color("gold") : Theme.color("foam")
            font { family: heading.font.family; pixelSize: 13; bold: true }
        }

        Text {
            anchors { right: parent.right; rightMargin: 20; bottom: parent.bottom; bottomMargin: 14 }
            text: (picker.multiple ? "v mark   " : "") + "j/k move   / search   ⏎ connect   esc close"
            color: Theme.color("muted")
            font { family: heading.font.family; pixelSize: 13 }
        }
    }

    Item {
        anchors.fill: parent
        focus: picker.mode !== "insert"

        Keys.onPressed: event => {
            const control = event.modifiers & Qt.ControlModifier;
            if (event.key === Qt.Key_Escape) {
                if (Object.keys(picker.marked).length > 0) {
                    picker.marked = {};
                    picker.mode = "normal";
                } else
                    picker.dismissed();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.text === "l") {
                picker.pick();
            } else if (event.text === "j" || event.key === Qt.Key_Down) {
                picker.move(1);
            } else if (event.text === "k" || event.key === Qt.Key_Up) {
                picker.move(-1);
            } else if (control && event.key === Qt.Key_D) {
                picker.move(6);
            } else if (control && event.key === Qt.Key_U) {
                picker.move(-6);
            } else if (event.text === "G") {
                list.currentIndex = picker.shown.length - 1;
            } else if (event.text === "g") {
                if (pending.running)
                    list.currentIndex = 0;
                else
                    pending.restart();
            } else if (event.text === "/" || event.text === "i") {
                picker.mode = "insert";
                if (event.text === "/")
                    input.text = "";
            } else if (event.text === "v" || event.text === "V") {
                picker.mode = picker.multiple ? "visual" : picker.mode;
                picker.mark();
            } else if (event.text === "q") {
                picker.dismissed();
            }
            event.accepted = true;
        }

        Timer {
            id: pending
            interval: 400
        }
    }

    Connections {
        target: input
        function onAccepted() {
            picker.pick();
        }
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: picker.mode === "insert"
        onActivated: picker.mode = "normal"
    }

    Shortcut {
        sequences: ["Down", "Ctrl+J", "Ctrl+N"]
        enabled: picker.mode === "insert"
        onActivated: picker.move(1)
    }

    Shortcut {
        sequences: ["Up", "Ctrl+K", "Ctrl+P"]
        enabled: picker.mode === "insert"
        onActivated: picker.move(-1)
    }
}

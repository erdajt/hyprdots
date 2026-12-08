import QtQuick
import Quickshell
import Quickshell.Io

// The clipboard history from cliphist. Enter pastes the entry into the window that had focus, dd forgets it.
Picker {
    id: clipboard

    // one file, overwritten by every image preview, so previews never pile up in memory
    readonly property string previews: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/hyprdots-clip"

    title: "lain :: what the wired remembers"
    tag: "[ layer 09 ]"
    removable: true
    items: []

    function describe(line) {
        const tab = line.indexOf("\t");
        const id = line.slice(0, tab);
        const text = line.slice(tab + 1);
        const image = /^\[\[ binary data .* (png|jpe?g|webp|gif|bmp) /i.test(text);
        return {
            key: id,
            name: image ? "image" : text.trim().replace(/\s+/g, " "),
            detail: image ? text.replace(/^\[\[ binary data | \]\]$/g, "") : "",
            badge: image ? "▣" : "",
            image: image
        };
    }

    Process {
        id: history
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: clipboard.items = text.split("\n").filter(line => line.includes("\t")).map(clipboard.describe)
        }
        onExited: code => {
            if (code !== 0)
                console.warn("cliphist list failed with", code);
        }
    }

    Process {
        id: forget
        property string entry: ""
        command: ["sh", "-c", "printf '%s\\t\\n' \"$1\" | cliphist delete", "sh", entry]
        onExited: code => {
            if (code !== 0)
                console.warn("Could not forget the clipboard entry", entry);
            history.running = true;
        }
    }

    onRemoved: item => {
        forget.entry = item.key;
        forget.running = true;
    }

    preview: Item {
        id: preview

        readonly property var entry: clipboard.current
        property string text: ""
        property string image: ""

        onEntryChanged: {
            text = "";
            image = "";
            if (!entry)
                return;
            reader.command = entry.image
                ? ["sh", "-c", "cliphist decode \"$1\" > \"$2\" && echo \"$2\"", "sh", entry.key, clipboard.previews]
                : ["sh", "-c", "cliphist decode \"$1\" | head -c 4001", "sh", entry.key];
            reader.running = true;
        }

        Process {
            id: reader
            stdout: StdioCollector {
                onStreamFinished: {
                    if (preview.entry && preview.entry.image)
                        preview.image = "file://" + text.trim();
                    else
                        preview.text = text.length > 4000 ? text.slice(0, 4000) + "\n…" : text;
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Theme.color("surface"), 0.85)
            border.color: Theme.color("highlight_med")
            clip: true

            Image {
                anchors { fill: parent; margins: 12 }
                visible: preview.image !== ""
                source: preview.image
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
            }

            Text {
                anchors { fill: parent; margins: 14 }
                visible: preview.image === ""
                text: preview.text
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                elide: Text.ElideRight
                color: Theme.color("text")
                font { family: "CaskaydiaCove Nerd Font Mono"; pixelSize: 13 }
            }
        }
    }

    onChosen: picks => {
        Session.script("clipboard.sh", ["paste", picks[0].key]);
        dismissed();
    }
}

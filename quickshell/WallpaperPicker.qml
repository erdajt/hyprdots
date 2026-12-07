import QtQuick
import Quickshell
import Quickshell.Io

// Picks the current theme's wallpaper. Dynamic ones are previewed in the theme's colors.
Picker {
    id: wallpapers

    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"

    title: "lain :: what should the wired show you"
    tag: "[ layer 07 ]"
    items: []

    function describe(path) {
        const parts = path.split("/");
        const dynamic = parts[parts.length - 2] === "dynamic" || path.endsWith(".ascii.json");
        const animated = /\.(gif|webp)$/i.test(path) || path.endsWith(".ascii.json");
        return {
            key: path,
            name: parts[parts.length - 1].replace(/\.ascii\.json$/, ""),
            detail: parts[parts.length - 2],
            icon: path.endsWith(".ascii.json") ? "" : "file://" + path,
            badge: (path === Theme.wallpaper ? "● " : "") + [dynamic ? "◈ dynamic" : "", animated ? "▶ animated" : ""].filter(Boolean).join("  "),
            dynamic: dynamic
        };
    }

    Process {
        running: true
        command: [wallpapers.scripts + "wallpaper.sh", "list", Theme.name]
        stdout: StdioCollector {
            onStreamFinished: {
                wallpapers.items = text.split("\n").filter(Boolean).map(wallpapers.describe);
                const at = wallpapers.items.findIndex(item => item.key === Theme.wallpaper);
                if (at >= 0)
                    Qt.callLater(() => wallpapers.move(at));
            }
        }
    }

    preview: Item {
        id: preview

        readonly property string path: wallpapers.current ? wallpapers.current.key : ""
        readonly property bool ascii: path.endsWith(".ascii.json")
        property string themed: ""
        property bool stale: false

        onPathChanged: {
            themed = "";
            if (!wallpapers.current || !wallpapers.current.dynamic || path.endsWith(".ascii.json"))
                return;
            if (render.running)
                stale = true;
            else
                render.running = true;
        }

        Process {
            id: render
            command: [wallpapers.scripts + "dynamic-wallpaper.py", Theme.name, preview.path]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (!preview.stale && text.trim())
                        preview.themed = "file://" + text.trim();
                }
            }
            onExited: code => {
                if (preview.stale) {
                    preview.stale = false;
                    running = true;
                } else if (code !== 0) {
                    console.warn("Could not draw", preview.path, "in", Theme.name);
                }
            }
        }

        Rectangle {
            id: stage
            width: parent.width
            height: width * 9 / 16
            color: Theme.color("surface")
            border.color: Theme.color("highlight_med")
            clip: true

            AnimatedImage {
                anchors { fill: parent; margins: 1 }
                visible: !preview.ascii
                source: !preview.path || preview.path.endsWith(".ascii.json") ? "" : preview.themed || "file://" + preview.path
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 960
                asynchronous: true
                cache: false
            }

            Loader {
                active: preview.ascii
                anchors.centerIn: parent
                sourceComponent: AsciiCanvas {
                    source: "file://" + preview.path
                    palette: Theme.colors
                    scale: stage.width / width
                }
            }
        }

        Text {
            anchors { top: stage.bottom; topMargin: 14 }
            width: parent.width
            wrapMode: Text.Wrap
            text: !wallpapers.current ? "" : wallpapers.current.dynamic
                ? "◈ dynamic: redrawn in " + Theme.name + " when you switch themes"
                : "shown as it is"
            color: Theme.color("subtle")
            font { family: "CaskaydiaCove Nerd Font Mono"; pixelSize: 13 }
        }
    }

    onChosen: picks => {
        Session.script("wallpaper.sh", ["set", Theme.name, picks[0].key]);
        dismissed();
    }
}

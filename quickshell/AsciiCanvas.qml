import QtQuick
import Quickshell.Io

// An animated picture made by art/console_art.py --format cells, drawn in the given palette.
// source is the json written next to the cells; it only advances while running and out of game mode, at 8x16 pixels a cell.
ShaderEffect {
    id: canvas

    required property url source
    required property var palette
    property bool running: true
    property var meta: ({ columns: 0, lines: 0, frames: 0, frameSeconds: 1 })
    property real frame: 0
    readonly property vector2d grid: Qt.vector2d(meta.columns, meta.lines)
    readonly property url folder: String(source).replace(/[^/]*$/, "")
    property color c0: palette[0] || "transparent"
    property color c1: palette[1] || "transparent"
    property color c2: palette[2] || "transparent"
    property color c3: palette[3] || "transparent"
    property color c4: palette[4] || "transparent"
    property color c5: palette[5] || "transparent"
    property color c6: palette[6] || "transparent"
    property color c7: palette[7] || "transparent"
    property color c8: palette[8] || "transparent"
    property color c9: palette[9] || "transparent"
    property color c10: palette[10] || "transparent"
    property color c11: palette[11] || "transparent"
    property color c12: palette[12] || "transparent"
    property color c13: palette[13] || "transparent"
    property color c14: palette[14] || "transparent"
    property color c15: palette[15] || "transparent"
    property Image cells: Image {
        source: canvas.meta.cells ? canvas.folder + canvas.meta.cells : ""
        smooth: false
        mipmap: false
        visible: false
    }
    property Image glyphs: Image {
        source: canvas.meta.glyphs ? canvas.folder + canvas.meta.glyphs : ""
        smooth: false
        mipmap: false
        visible: false
    }

    width: meta.columns * 8
    height: meta.lines * 16
    vertexShader: Qt.resolvedUrl("shaders/ascii.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/ascii.frag.qsb")

    FileView {
        path: String(canvas.source).replace(/^file:\/\//, "")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                canvas.meta = JSON.parse(text());
            } catch (error) {
                console.warn("Could not read the ascii animation", path, error);
            }
        }
    }

    Timer {
        interval: canvas.meta.frameSeconds * 1000
        repeat: true
        running: canvas.running && canvas.visible && canvas.meta.frames > 1 && !Switches.game
        onTriggered: canvas.frame = (canvas.frame + 1) % canvas.meta.frames
    }
}

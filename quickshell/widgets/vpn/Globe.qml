import QtQuick
import qs
import "land.js" as Land

// An ascii earth lit from the upper left. It turns slowly until fly() swings it round to a place and marks it.
Item {
    id: globe

    property int columns: 40
    property int rows: 20
    property real longitude: 20
    property real latitude: 20
    property real markLatitude: NaN
    property real markLongitude: NaN
    property bool turning: true
    property bool blink: true
    readonly property var layers: draw(longitude, latitude, markLatitude, markLongitude)
    readonly property string shades: ":=+*#%@"
    readonly property font mono: Qt.font({ family: "CaskaydiaCove Nerd Font Mono", pixelSize: 14 })

    function fly(latitude, longitude) {
        markLatitude = latitude;
        markLongitude = longitude;
        turning = false;
        const here = ((globe.longitude % 360) + 360) % 360;
        const there = ((longitude % 360) + 360) % 360;
        flight.stop();
        globe.longitude = here;
        toLongitude.to = here + 360 + ((there - here + 360) % 360);
        toLatitude.to = Math.max(-45, Math.min(60, latitude));
        flight.start();
    }

    function rest() {
        markLatitude = NaN;
        markLongitude = NaN;
        flight.stop();
        turning = true;
    }

    function draw(longitude, latitude, markLatitude, markLongitude) {
        const radians = Math.PI / 180;
        const sinView = Math.sin(latitude * radians), cosView = Math.cos(latitude * radians);
        const light = [-0.55, 0.5, 0.67];
        let sea = "", land = "", mark = "";
        let markColumn = -1, markRow = -1;
        if (!isNaN(markLatitude)) {
            const lat = markLatitude * radians, lon = (markLongitude - longitude) * radians;
            if (sinView * Math.sin(lat) + cosView * Math.cos(lat) * Math.cos(lon) > 0) {
                markColumn = Math.floor((Math.cos(lat) * Math.sin(lon) + 1) * columns / 2);
                markRow = Math.floor((1 - (cosView * Math.sin(lat) - sinView * Math.cos(lat) * Math.cos(lon))) * rows / 2);
            }
        }
        for (let row = 0; row < rows; row++) {
            for (let column = 0; column < columns; column++) {
                const x = (column + 0.5) / columns * 2 - 1;
                const y = 1 - (row + 0.5) / rows * 2;
                const distance = x * x + y * y;
                mark += row === markRow && column === markColumn ? "●" : " ";
                if (distance > 1) {
                    sea += " ";
                    land += " ";
                    continue;
                }
                const z = Math.sqrt(1 - distance);
                const lat = Math.asin(y * cosView + z * sinView) / radians;
                const lon = longitude + Math.atan2(x, z * cosView - y * sinView) / radians;
                const lit = Math.max(0, x * light[0] + y * light[1] + z * light[2]);
                if (Land.at(lat, lon)) {
                    land += shades[Math.min(shades.length - 1, Math.floor(lit * shades.length))];
                    sea += " ";
                } else {
                    land += " ";
                    sea += lit > 0.12 ? "·" : " ";
                }
            }
            sea += "\n";
            land += "\n";
            mark += "\n";
        }
        return { sea, land, mark };
    }

    width: sea.implicitWidth
    height: sea.implicitHeight

    ParallelAnimation {
        id: flight
        NumberAnimation { id: toLongitude; target: globe; property: "longitude"; duration: 2600; easing.type: Easing.InOutCubic }
        NumberAnimation { id: toLatitude; target: globe; property: "latitude"; duration: 2600; easing.type: Easing.InOutCubic }
    }

    Timer {
        interval: 100
        repeat: true
        running: globe.turning && globe.visible && !Switches.game
        onTriggered: globe.longitude = (globe.longitude + 0.8) % 360
    }

    Timer {
        interval: 500
        repeat: true
        running: !isNaN(globe.markLatitude) && globe.visible
        onTriggered: globe.blink = !globe.blink
    }

    Text {
        id: sea
        text: globe.layers.sea
        color: Theme.color("highlight_med")
        lineHeight: 0.9
        font: globe.mono
    }

    Text {
        text: globe.layers.land
        color: Theme.color("foam")
        lineHeight: 0.9
        font: globe.mono
    }

    Text {
        visible: globe.blink
        text: globe.layers.mark
        color: Theme.color("love")
        lineHeight: 0.9
        font { family: globe.mono.family; pixelSize: globe.mono.pixelSize; bold: true }
    }
}

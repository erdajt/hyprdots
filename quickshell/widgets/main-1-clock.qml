import QtQuick
import Quickshell
import qs

Card {
    id: card

    readonly property var digits: ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
        "111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"]

    function blocks(time) {
        const lines = [];
        for (let row = 0; row < 5; row++) {
            let line = "";
            for (let place = 0; place < 4; place++) {
                if (place === 2)
                    line += "01010"[row] + "0";
                line += digits[time[place]].substr(row * 3, 3) + "0";
            }
            lines.push(line.slice(0, -1).replace(/1/g, "██").replace(/0/g, "  "));
        }
        return lines.join("\n");
    }

    title: "present day, present time"
    tag: "[ layer 01 ]"
    span: 2

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: card.blocks(Qt.formatTime(clock.date, "HHmm"))
            color: Theme.color("rose")
            lineHeight: 0.8
            font { family: card.mono.family; pixelSize: 15 }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd, d MMMM yyyy").toLowerCase()
            color: Theme.color("subtle")
            font: card.mono
        }
    }
}

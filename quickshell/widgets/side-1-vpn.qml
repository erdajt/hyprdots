import QtQuick
import Quickshell
import Quickshell.Io
import qs
import "vpn"
import "../Search.js" as Search

// Mullvad VPN: pick a city with j/k or / to search, enter connects, d disconnects. Click the card to type.
Card {
    id: card

    property var status: ({ state: "unknown" })
    property var relays: []
    property string query: ""
    property bool searching: false
    readonly property var shown: Search.filter(relays, query)
    readonly property var picked: shown[list.currentIndex] || null
    readonly property var location: status.details ? status.details.location : null

    function parse(text) {
        const relays = [];
        let country = null;
        for (const line of text.split("\n")) {
            const countryLine = line.match(/^(\S.*) \((\w+)\)$/);
            const cityLine = line.match(/^\t(.+) \((\w+)\) @ (-?[\d.]+)°N, (-?[\d.]+)°W$/);
            if (countryLine)
                country = { name: countryLine[1], code: countryLine[2] };
            else if (cityLine && country)
                relays.push({
                    key: country.code + " " + cityLine[2],
                    name: cityLine[1],
                    detail: country.name,
                    country: country.code,
                    city: cityLine[2],
                    latitude: Number(cityLine[3]),
                    longitude: Number(cityLine[4])
                });
        }
        return relays;
    }

    function connect() {
        if (!picked)
            return;
        globe.fly(picked.latitude, picked.longitude);
        Quickshell.execDetached(["sh", "-c", 'mullvad relay set location "$1" "$2" && mullvad connect', "sh", picked.country, picked.city]);
    }

    function follow() {
        const here = status.details ? status.details.location : null;
        if (status.state === "disconnected" || status.state === "error")
            globe.rest();
        else if (status.state === "connected" && here && here.latitude !== undefined && here.mullvad_exit_ip)
            globe.fly(here.latitude, here.longitude);
    }

    title: "protocol 7"
    tag: "[ layer 09 ]"
    onStatusChanged: follow()

    Process {
        running: true
        command: ["mullvad", "relay", "list"]
        stdout: StdioCollector {
            onStreamFinished: card.relays = card.parse(text)
        }
    }

    Process {
        id: listen
        running: true
        command: ["mullvad", "status", "-j", "listen"]
        stdout: SplitParser {
            onRead: line => {
                // the stream also carries mullvad's other news, like its whole relay list, most of a megabyte
                if (line.length > 65536)
                    return;
                try {
                    const status = JSON.parse(line);
                    if (status.state !== undefined)
                        card.status = status;
                } catch (error) {
                    console.warn("Could not read the mullvad status:", line);
                }
            }
        }
        onExited: card.status = { state: "missing" }
    }

    Column {
        width: parent.width
        spacing: 10

        MouseArea {
            width: parent.width
            height: globe.height
            onClicked: keys.forceActiveFocus()

            Globe {
                id: globe
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            font: card.mono
            text: ({
                connected: "● connected · " + (card.location ? [card.location.city, card.location.country].filter(Boolean).join(", ") : ""),
                connecting: "◌ connecting…",
                disconnecting: "◌ letting go…",
                disconnected: "○ unprotected · the wired can see you",
                error: "✕ " + (card.status.details?.cause || "blocked"),
                missing: "✕ mullvad isn't running",
                unknown: "…"
            })[card.status.state] || card.status.state
            color: ({ connected: Theme.color("foam"), connecting: Theme.color("gold"), disconnecting: Theme.color("gold") })[card.status.state] || Theme.color("love")
        }

        Rectangle {
            width: parent.width
            height: 28
            radius: 4
            visible: card.searching || card.query !== ""
            color: Theme.color("surface")
            border.color: card.searching ? Theme.color("rose") : Theme.color("highlight_med")

            TextInput {
                id: search
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.color("text")
                font: card.mono
                onTextChanged: {
                    card.query = text;
                    list.currentIndex = 0;
                }
                onAccepted: card.connect()
                Keys.onEscapePressed: {
                    card.searching = false;
                    keys.forceActiveFocus();
                }
            }
        }

        ListView {
            id: list

            width: parent.width
            height: 4 * 26
            clip: true
            model: card.shown
            highlightMoveDuration: 60
            boundsBehavior: Flickable.StopAtBounds

            highlight: Rectangle {
                color: Theme.color("overlay")
                radius: 4
            }

            delegate: Item {
                required property var modelData
                required property int index

                width: list.width
                height: 26

                Text {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.name
                    color: index === list.currentIndex ? Theme.color("text") : Theme.color("subtle")
                    font: card.mono
                }

                Text {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: modelData.detail
                    color: Theme.color("muted")
                    font: card.mono
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        list.currentIndex = index;
                        keys.forceActiveFocus();
                    }
                    onDoubleClicked: card.connect()
                }
            }
        }

        Text {
            text: keys.activeFocus || search.activeFocus ? "j/k move  / search  ⏎ connect  d disconnect" : "click to take the controls"
            color: Theme.color("muted")
            font { family: card.mono.family; pixelSize: 12 }
        }
    }

    Item {
        id: keys

        Keys.onPressed: event => {
            if (event.text === "j" || event.key === Qt.Key_Down)
                list.currentIndex = Math.min(card.shown.length - 1, list.currentIndex + 1);
            else if (event.text === "k" || event.key === Qt.Key_Up)
                list.currentIndex = Math.max(0, list.currentIndex - 1);
            else if (event.text === "G")
                list.currentIndex = card.shown.length - 1;
            else if (event.text === "g")
                list.currentIndex = 0;
            else if (event.text === "/") {
                card.searching = true;
                search.text = "";
                search.forceActiveFocus();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.text === "l")
                card.connect();
            else if (event.text === "d")
                Quickshell.execDetached(["mullvad", "disconnect"]);
            else if (event.key === Qt.Key_Escape)
                search.text = "";
            else
                return;
            event.accepted = true;
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Your GitHub year and the lines your commits added and removed each day of the last two weeks.
Card {
    id: card

    readonly property string cache: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/hyprdots/github.json"
    property var data: null
    property string problem: ""

    function shade(level) {
        return level === 0 ? Theme.color("overlay") : String(Qt.tint(Theme.color("surface"), Qt.alpha(Theme.color("iris"), 0.25 + level * 0.1875)));
    }

    function calendar(weeks) {
        const counts = [].concat(...weeks).filter(count => count > 0).sort((a, b) => a - b);
        const steps = [0.25, 0.5, 0.75].map(part => counts[Math.floor(part * (counts.length - 1))] || 1);
        const lines = [];
        for (let day = 0; day < 7; day++)
            lines.push(weeks.map(week => {
                const count = week[day];
                if (count === undefined)
                    return "  ";
                const level = count === 0 ? 0 : 1 + steps.filter(step => count > step).length;
                return `<font color="${shade(level)}">${count === 0 ? "·" : "■"}</font> `;
            }).join(""));
        return lines.join("<br>");
    }

    function bars(days, field, height, up) {
        const most = Math.max(1, ...days.map(day => Math.max(day.added, day.removed)));
        const lines = [];
        for (let row = 0; row < height; row++)
            lines.push(days.map(day => {
                const size = day[field] ? Math.ceil(Math.log10(1 + day[field]) / Math.log10(1 + most) * height) : 0;
                return (up ? height - row <= size : row < size) ? " ███" : "    ";
            }).join(""));
        return lines.join("\n");
    }

    function sum(field) {
        return data.days.reduce((total, day) => total + day[field], 0);
    }

    function short(number) {
        return number >= 10000 ? Math.round(number / 1000) + "k" : number >= 1000 ? (number / 1000).toFixed(1) + "k" : String(number);
    }

    title: data ? "the wired remembers " + data.login : "the wired remembers"
    tag: "[ layer 08 ]"
    span: 2

    FileView {
        path: card.cache
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                card.data = JSON.parse(text());
            } catch (error) {
                console.warn("Could not read", path, error);
            }
            if (Date.now() / 1000 - (card.data?.updated || 0) > 900)
                collect.running = true;
        }
        onLoadFailed: collect.running = true
    }

    Process {
        id: collect
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/github.py"]
        stderr: StdioCollector {
            onStreamFinished: card.problem = text.trim()
        }
    }

    Text {
        visible: !card.data
        text: card.problem ? card.problem + "\nis gh logged in? gh auth login" : "dialing the wired…"
        color: card.problem ? Theme.color("love") : Theme.color("muted")
        font: card.mono
    }

    Column {
        visible: card.data !== null
        width: parent.width
        spacing: 14

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            textFormat: Text.StyledText
            text: card.data ? card.calendar(card.data.weeks) : ""
            font: card.mono
        }

        Text {
            text: card.data ? `${card.data.total} contributions and ${card.data.commits} commits this year` : ""
            color: Theme.color("subtle")
            font: card.mono
        }

        Row {
            spacing: 24

            Column {
                Text {
                    text: card.data ? card.bars(card.data.days, "added", 4, true) : ""
                    color: Theme.color("foam")
                    lineHeight: 0.8
                    font: card.mono
                }
                Text {
                    text: card.data ? card.data.days.map(day => " " + day.date.slice(8)).join(" ") : ""
                    color: Theme.color("muted")
                    font: card.mono
                }
                Text {
                    text: card.data ? card.bars(card.data.days, "removed", 3, false) : ""
                    color: Theme.color("love")
                    lineHeight: 0.8
                    font: card.mono
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    text: card.data ? "+" + card.short(card.sum("added")) + " lines" : ""
                    color: Theme.color("foam")
                    font: card.mono
                }
                Text {
                    text: card.data ? "−" + card.short(card.sum("removed")) + " lines" : ""
                    color: Theme.color("love")
                    font: card.mono
                }
                Text {
                    text: card.data ? card.sum("commits") + " commits" : ""
                    color: Theme.color("gold")
                    font: card.mono
                }
                Text {
                    text: "in two weeks"
                    color: Theme.color("muted")
                    font: card.mono
                }
            }
        }
    }
}

import QtQuick
import Quickshell

// Starts applications; v marks several to start at once.
Picker {
    id: launcher

    title: "navi :: open a channel"
    tag: "[ layer 03 ]"
    multiple: true
    items: DesktopEntries.applications.values
        .filter(entry => !entry.noDisplay)
        .map(entry => ({
            key: entry.id,
            name: entry.name,
            detail: entry.comment || entry.genericName,
            icon: Quickshell.iconPath(entry.icon, true),
            boost: Usage.boost(entry),
            entry: entry
        }))
        .sort((a, b) => b.boost - a.boost || a.name.localeCompare(b.name))

    onChosen: picks => {
        for (const pick of picks)
            Session.spawn(["gtk-launch", pick.key]);
        dismissed();
    }
}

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

    // through hyprland, so apps get the session's environment and not the shell's Qt scale
    function launch(id) {
        if (!/^[\w.-]+$/.test(id)) {
            console.warn("Not launching an app with an unusual desktop id:", id);
            return;
        }
        Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.exec_cmd("gtk-launch ${id}"))`]);
    }

    onChosen: picks => {
        for (const pick of picks)
            launch(pick.key);
        dismissed();
    }
}

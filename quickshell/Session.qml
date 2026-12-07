pragma Singleton

import Quickshell

// Starts commands through hyprland, so they get the session's environment and not the shell's Qt scale.
Singleton {
    function quote(argument) {
        return "'" + String(argument).replace(/'/g, "'\\''") + "'";
    }

    function spawn(command) {
        const line = command.map(quote).join(" ");
        if (/[\u0000-\u001f]/.test(line)) {
            console.warn("Not starting a command with control characters:", line);
            return;
        }
        Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.exec_cmd(${JSON.stringify(line)}))`]);
    }

    function script(name, args) {
        spawn([Quickshell.env("HOME") + "/.config/hypr/scripts/" + name].concat(args));
    }
}

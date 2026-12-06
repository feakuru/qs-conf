pragma Singleton
import Quickshell

// The shell's own windows that take the keyboard (exclusive keyboard focus)
// and are open right now; they report themselves through ShellPrompt. While
// one is open, a focused text field can only be in it. The on-screen
// keyboard's auto-show needs this: for a field in a layer surface, the
// daemon's osk.input names whatever Hyprland window had focus before.
Singleton {
    id: shellPrompts

    // The open ShellPrompts, reassigned on every change so bindings update.
    property var openPrompts: []
    readonly property bool anyOpen: shellPrompts.openPrompts.length > 0
    // False while one that keeps the keyboard away (the program picker) is
    // open.
    readonly property bool oskAutoShowAllowed: shellPrompts.openPrompts.every(prompt => prompt.oskAutoShow)

    function setOpen(prompt, open: bool): void {
        let others = shellPrompts.openPrompts.filter(other => other !== prompt);
        shellPrompts.openPrompts = open ? others.concat([prompt]) : others;
    }
}

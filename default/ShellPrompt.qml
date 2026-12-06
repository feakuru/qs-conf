import QtQuick

// Reports a window that takes the keyboard (WlrKeyboardFocus.Exclusive) to
// ShellPrompts while it's visible. Put one in every such window:
//
//     ShellPrompt {
//         window: myPrompt
//     }
QtObject {
    id: shellPrompt

    required property var window
    // Whether the on-screen keyboard may show itself for a text field in
    // the window.
    property bool oskAutoShow: true
    readonly property bool open: shellPrompt.window !== null && shellPrompt.window.visible

    onOpenChanged: ShellPrompts.setOpen(shellPrompt, shellPrompt.open)
    Component.onCompleted: ShellPrompts.setOpen(shellPrompt, shellPrompt.open)
    Component.onDestruction: ShellPrompts.setOpen(shellPrompt, false)
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keybinding cheatsheet, replacing the rofi-based scripts/help. Kept in its
// own directory (not quickshell/) because it has no tie to the bar — only
// super+slash and the Commands menu open it. Exposed over IPC as
// `qs -p ~/.config/bspwm/quickshell ipc call help toggle`.
// A fresh window per open (Loader) is required so bspwm focuses it and the
// filter field can be typed into; see HelpWindow.qml.
Singleton {
    id: root

    property bool opened: false
    readonly property var win: loader.item

    function open() { root.opened = true }
    function close() { root.opened = false }
    function toggle() { root.opened = !root.opened }

    IpcHandler {
        target: "help"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    Loader {
        id: loader
        active: root.opened
        sourceComponent: Component {
            HelpWindow {
                onDismissed: root.close()
            }
        }
    }
}

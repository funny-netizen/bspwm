import QtQuick
import Quickshell
import Quickshell.Io

// App launcher entry point (super+d, the bar's Launcher button, the Commands
// menu, or `qs ipc call applauncher toggle`). Keeps the window out of memory
// while closed; see MenuWindow.qml for why a fresh window per open matters.
Item {
    id: root

    property bool opened: false
    readonly property var win: loader.item

    function open() { root.opened = true }
    function close() { root.opened = false }
    function toggle() { root.opened = !root.opened }

    IpcHandler {
        target: "applauncher"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
        // current number of results (handy for scripts and tests)
        function count(): int { return root.win ? root.win.filtered.length : 0 }
    }

    Loader {
        id: loader
        active: root.opened
        sourceComponent: Component {
            AppLauncherWindow {
                onDismissed: root.close()
            }
        }
    }
}

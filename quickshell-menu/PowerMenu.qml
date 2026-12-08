import QtQuick
import Quickshell
import Quickshell.Io

// Power menu entry point (ctrl+alt+Delete, the Commands menu row, the bar's
// Power button if used, scripts/power, or `qs ipc call powermenu toggle`).
// The window only exists while the menu is open; see MenuWindow.qml.
Item {
    id: root

    property bool opened: false

    function open() { root.opened = true }
    function close() { root.opened = false }
    function toggle() { root.opened = !root.opened }

    IpcHandler {
        target: "powermenu"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    Loader {
        id: loader
        active: root.opened
        sourceComponent: Component {
            PowerMenuWindow {
                onDismissed: root.close()
            }
        }
    }
}

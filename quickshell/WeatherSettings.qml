pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Front-end for the bar weather module's config, replacing scripts/weather
// (which used rofi). Lives in quickshell/ because it is driven directly from
// the weather bar item — right-click the module or call
// `qs -p ~/.config/bspwm/quickshell ipc call weather-settings toggle`.
// The window is created fresh on every open so bspwm focuses it (see
// WeatherSettingsWindow.qml).
Singleton {
    id: root

    property bool opened: false
    readonly property var win: loader.item

    function open() { root.opened = true }
    function close() { root.opened = false }
    function toggle() { root.opened = !root.opened }

    // Write processes live here, not in the window: dismissing the window
    // destroys its children, which used to kill a write before it completed.
    Process { id: writerLoc }
    Process { id: writerUnit }
    Process { id: removerLoc }
    Process { id: removerUnit }

    function writeValue(proc, path, value) {
        proc.command = ["sh", "-c", "printf '%s\\n' \"$0\" > \"$1\"", value, path]
        proc.running = false
        proc.running = true
    }

    function save(locPath, loc, unitPath, unit) {
        if (loc) writeValue(writerLoc, locPath, loc)
        else {
            removerLoc.command = ["rm", "-f", locPath]
            removerLoc.running = false
            removerLoc.running = true
        }
        if (unit) writeValue(writerUnit, unitPath, unit)
        else {
            removerUnit.command = ["rm", "-f", unitPath]
            removerUnit.running = false
            removerUnit.running = true
        }
    }

    IpcHandler {
        target: "weather-settings"
        function toggle(): void { root.toggle() }
        function open(): void { root.open() }
        function close(): void { root.close() }
    }

    Loader {
        id: loader
        active: root.opened
        sourceComponent: Component {
            WeatherSettingsWindow {
                onDismissed: root.close()
            }
        }
    }
}

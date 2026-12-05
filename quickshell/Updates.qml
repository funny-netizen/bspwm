import QtQuick
import Quickshell
import Quickshell.Io

// Pending-updates indicator, presence-gated: hidden at zero, an icon +
// count pill when pacman has upgrades. The check is root-free and lock-free
// (`checkupdates` from pacman-contrib syncs a private copy of the db, so the
// count is always fresh and the system db is never touched), polled hourly
// plus shortly after the upgrade terminal is opened; middle click re-checks
// now. Official repos only.
BarModule {
    id: root

    property int count: 0
    visible: count > 0
    icon: "󰚰"
    iconColor: Theme.accent
    label: String(count)

    Process {
        id: checkProc
        command: ["sh", "-c",
            "checkupdates 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onStreamFinished: root.count = parseInt(text.trim()) || 0
        }
    }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: checkProc.running = true
    }

    // the upgrade runs in a detached terminal — recheck a few minutes
    // after it was opened so the pill clears without waiting out the hour
    Timer {
        id: recheck
        interval: 5 * 60 * 1000
        onTriggered: checkProc.running = true
    }

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            checkProc.running = true
        } else {
            Quickshell.execDetached(["kitty", "-e", "sh", "-c",
                "sudo pacman -Syu; " +
                "printf '\\ndone - press enter to close '; read _"])
            recheck.restart()
        }
    }
}

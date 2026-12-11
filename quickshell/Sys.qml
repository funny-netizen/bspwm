pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "notifications"

// Lightweight system metrics: cpu/mem/disk on a 3s tick, network on 10s.
Singleton {
    id: root

    property real cpu: 0
    property real mem: 0
    property real disk: 0
    property real gpu: 0
    property real vram: 0
    property bool hasBattery: false
    property real battery: 0
    property bool batteryCharging: false
    property string netName: ""
    property string netType: ""
    property bool vpnOn: false
    property string vpnName: ""
    // Which controller actually owns the connection: NetworkManager or dhcpcd.
    // Both may be installed, but only one should manage a given interface.
    property string networkBackend: "none"
    readonly property bool networkManagerActive: networkBackend === "networkmanager"
    readonly property bool dhcpcdActive: networkBackend === "dhcpcd"
    property bool screenshotActive: false   // Flameshot currently open

    readonly property string netIcon: vpnOn ? "󰦝"
                                    : netType.indexOf("wireless") !== -1 ? "󰤨"
                                    : netType.indexOf("ethernet") !== -1 ? "󰈀"
                                    : "󰤭"
    readonly property bool online: netName !== ""

    property var _prev: ({ idle: 0, total: 0 })

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: statProc.running = true
    }

    Timer {
        interval: 500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: screenshotProc.running = true
    }
    Process {
        id: screenshotProc
        command: ["sh", "-c", "pgrep -x flameshot >/dev/null 2>&1"]
        onExited: code => root.screenshotActive = code === 0
    }

    Process {
        id: statProc
        command: ["sh", "-c",
            "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable)' /proc/meminfo; df --output=pcent / | tail -1; " +
            "for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && echo \"BAT $(cat \"$b/capacity\") $(cat \"$b/status\")\" && break; done; " +
            "command -v nvidia-smi >/dev/null 2>&1 && echo \"GPU $(nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits)\"; true"]
        stdout: StdioCollector {
            onStreamFinished: root.parseStat(text)
        }
    }

    function parseStat(t) {
        const lines = t.trim().split("\n")
        let memTotal = 0, memAvail = 0, foundBattery = false
        for (const line of lines) {
            if (line.startsWith("cpu ")) {
                const f = line.trim().split(/\s+/).slice(1).map(Number)
                const idle = f[3] + (f[4] || 0)
                const total = f.reduce((a, b) => a + b, 0)
                const dIdle = idle - _prev.idle
                const dTotal = total - _prev.total
                if (_prev.total > 0 && dTotal > 0)
                    cpu = Math.max(0, Math.min(100, 100 * (1 - dIdle / dTotal)))
                _prev = { idle: idle, total: total }
            } else if (line.startsWith("MemTotal:")) {
                memTotal = parseInt(line.split(/\s+/)[1])
            } else if (line.startsWith("MemAvailable:")) {
                memAvail = parseInt(line.split(/\s+/)[1])
            } else if (line.startsWith("BAT ")) {
                const parts = line.split(/\s+/)
                foundBattery = true
                battery = parseInt(parts[1])
                batteryCharging = parts[2] === "Charging"
            } else if (line.startsWith("GPU ")) {
                const g = line.slice(4).split(",").map(s => parseFloat(s.trim()))
                gpu = g[0] || 0
                vram = g[2] > 0 ? 100 * g[1] / g[2] : 0
            } else if (line.indexOf("%") !== -1) {
                disk = parseInt(line)
            }
        }
        if (memTotal > 0)
            mem = 100 * (1 - memAvail / memTotal)
        hasBattery = foundBattery
    }

    property bool capsOn: false
    // DND state lives in the Quickshell notification server (no dunstctl)
    readonly property bool dndOn: Notifications.dndOn
    property bool micMuted: false
    // popups need a compositor for their transparent fullscreen catcher;
    // Popout degrades to card-only windows when picom isn't running
    property bool composited: true

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: capsProc.running = true
    }

    // one process per tick covers the remaining X11 indicators:
    // caps lock + default-source mute + compositor presence
    Process {
        id: capsProc
        command: ["sh", "-c", "xset q | awk '/Caps Lock/{print $4}'; " +
            "pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null; " +
            "pgrep -x picom >/dev/null && echo comp || echo nocomp"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                root.capsOn = lines[0] === "on"
                root.micMuted = lines[1] === "Mute: yes"
                root.composited = lines[2] !== "nocomp"
            }
        }
    }

    // fast re-poll so the mic icon settles right after a toggle instead of
    // waiting out the 1s tick
    Timer {
        id: indicatorRefresh
        interval: 300
        onTriggered: capsProc.running = true
    }

    function toggleMicMute() {
        Quickshell.execDetached(["pactl", "set-source-mute",
                                 "@DEFAULT_SOURCE@", "toggle"])
        micMuted = !micMuted
        indicatorRefresh.restart()
    }

    function toggleDnd() { Notifications.toggleDnd() }

    function popNotification() { Notifications.pop() }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: netStatusProc.running = true
    }

    // Ask the shared helper which backend is live before querying it. The
    // separate network popup runs the same helper, so both views agree.
    Process {
        id: netStatusProc
        command: [Theme.configDir + "/scripts/network-backend", "status"]
        stdout: StdioCollector {
            onStreamFinished: root.applyNetworkStatus(text)
        }
    }

    function clearNetworkState() {
        root.netName = ""
        root.netType = ""
        root.vpnOn = false
        root.vpnName = ""
    }

    function applyNetworkStatus(raw) {
        let backend = "none"
        let name = ""
        let type = ""
        for (const line of raw.trim().split("\n")) {
            const i = line.indexOf(" ")
            if (i < 0)
                continue
            const key = line.slice(0, i)
            const value = line.slice(i + 1)
            if (key === "backend") backend = value
            else if (key === "name") name = value
            else if (key === "type") type = value
        }

        root.networkBackend = (backend === "networkmanager" || backend === "dhcpcd")
            ? backend : "none"

        if (root.networkBackend === "networkmanager") {
            // nmcli path below is unchanged; just keep stale dhcpcd values
            // from showing while its stdout is in flight.
            root.clearNetworkState()
            netProc.running = true
        } else if (root.networkBackend === "dhcpcd") {
            netProc.running = false
            root.netName = name
            root.netType = type
            root.vpnOn = false
            root.vpnName = ""
        } else {
            netProc.running = false
            root.clearNetworkState()
        }
    }

    // primary transport + vpn tracked separately: a vpn/wireguard/tun
    // connection rides ON a transport, it isn't one
    Process {
        id: netProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show", "--active"]
        stdout: StdioCollector {
            onStreamFinished: {
                // A late nmcli result must not overwrite the dhcpcd state.
                if (root.networkBackend !== "networkmanager")
                    return
                let name = "", type = "", vName = "", vOn = false
                for (const line of text.trim().split("\n")) {
                    const i = line.lastIndexOf(":")
                    if (i <= 0)
                        continue
                    const n = line.slice(0, i), t = line.slice(i + 1)
                    if (t === "loopback")
                        continue
                    if (t === "vpn" || t === "wireguard" || t === "tun") {
                        vOn = true
                        vName = n
                    } else if (name === "") {
                        name = n
                        type = t
                    }
                }
                root.netName = name
                root.netType = type
                root.vpnOn = vOn
                root.vpnName = vName
            }
        }
    }
}

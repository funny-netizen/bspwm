import QtQuick
import Quickshell
import Quickshell.Io

// All network state and commands live here; shell.qml is only views.
// Commands are the same as before (nmcli + bluetoothctl) so behavior is
// preserved — only the structure is new.
Item {
    id: root
    visible: false

    property var devices: []
    property bool wifiOn: false
    property var nets: []
    property var savedWifi: []
    property var vpns: []
    property bool scanning: false
    property bool busy: false
    property string status: ""
    property string pwFor: ""

    property bool btPresent: false
    property bool btOn: false
    property var btDevices: []
    property var btFound: []
    property bool btScanning: false

    readonly property string wifiDev: {
        for (const d of devices)
            if (d.type === "wifi") return d.dev
        return ""
    }

    Component.onCompleted: refresh(false)

    // ---- commands -------------------------------------------------------

    property var _err: []

    function run(cmd, msg) {
        if (busy) return
        busy = true
        status = msg
        _err = []
        action.command = cmd
        action.running = true
    }

    Process {
        id: action
        stderr: SplitParser {
            onRead: line => { if (line.trim() !== "") root._err.push(line.trim()) }
        }
        onExited: code => {
            root.busy = false
            root.status = code === 0
                ? "done"
                : (root._err.length ? root._err[root._err.length - 1] : "failed")
            root.refresh(false)
        }
    }

    function refresh(rescan) {
        deviceList.running = true
        wifiRadio.running = true
        connections.running = true
        btController.running = true
        btKnown.running = true
        scanning = true
        wifiScan.command = ["sh", "-c",
            "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan "
            + (rescan ? "yes" : "no")]
        wifiScan.running = true
    }

    function connectTo(net) {
        if (net.inUse)
            run(["nmcli", "d", "disconnect", wifiDev], "disconnecting…")
        else if (savedWifi.indexOf(net.ssid) !== -1)
            run(["nmcli", "c", "up", "id", net.ssid], "connecting to " + net.ssid + "…")
        else if (net.security === "" || net.security === "--")
            run(["nmcli", "dev", "wifi", "connect", net.ssid],
                "connecting to " + net.ssid + "…")
        else
            pwFor = net.ssid
    }

    function connectPw(ssid, pw) {
        pwFor = ""
        run(["nmcli", "dev", "wifi", "connect", ssid, "password", pw],
            "connecting to " + ssid + "…")
    }

    // ---- wifi / devices -------------------------------------------------

    property var _devs: []
    Process {
        id: deviceList
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "d"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(":")
                if (p.length >= 3 && (p[1] === "ethernet" || p[1] === "wifi"))
                    root._devs.push({ dev: p[0], type: p[1], state: p[2],
                                      conn: p.slice(3).join(":") })
            }
        }
        onRunningChanged: {
            if (running) root._devs = []
            else root.devices = root._devs
        }
    }

    Process {
        id: wifiRadio
        command: ["nmcli", "radio", "wifi"]
        stdout: SplitParser {
            onRead: line => root.wifiOn = line.trim() === "enabled"
        }
    }

    property var _saved: []
    property var _vpns: []
    Process {
        id: connections
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "c", "show"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(":")
                if (p.length < 3) return
                const active = p[p.length - 1] === "yes"
                const type = p[p.length - 2]
                const name = p.slice(0, p.length - 2).join(":")
                if (type.indexOf("wireless") !== -1)
                    root._saved.push(name)
                else if (type === "vpn" || type === "wireguard")
                    root._vpns.push({ name: name, active: active, external: false })
                // tun = auto profile for an externally managed device
                // (tailscale etc.): shown, but nmcli cannot restore it
                else if (type === "tun")
                    root._vpns.push({ name: name, active: active, external: true })
            }
        }
        onRunningChanged: {
            if (running) {
                root._saved = []
                root._vpns = []
            } else {
                root.savedWifi = root._saved
                root.vpns = root._vpns
            }
        }
    }

    property var _nets: []
    Process {
        id: wifiScan
        stdout: SplitParser {
            onRead: line => {
                const p = line.split(":")
                if (p.length < 4) return
                const ssid = p.slice(3).join(":").replace(/\\:/g, ":")
                if (ssid === "") return
                root._nets.push({ inUse: p[0] === "*", signal: parseInt(p[1]) || 0,
                                  security: p[2], ssid: ssid })
            }
        }
        onRunningChanged: {
            if (running) {
                root._nets = []
            } else {
                const best = {}
                for (const n of root._nets)
                    if (!best[n.ssid] || n.signal > best[n.ssid].signal || n.inUse)
                        best[n.ssid] = n
                root.nets = Object.values(best)
                    .sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal))
                root.scanning = false
            }
        }
    }

    function sigGlyph(s) {
        return s < 20 ? "󰤯" : s < 45 ? "󰤟" : s < 70 ? "󰤢" : s < 88 ? "󰤥" : "󰤨"
    }

    // ---- throughput -----------------------------------------------------

    property var _netPrev: ({})
    property var netRates: ({})

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: speedProc.running = true
    }

    Process {
        id: speedProc
        command: ["cat", "/proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = Date.now()
                const prev = root._netPrev
                const next = {}
                const rates = {}
                for (const line of text.split("\n")) {
                    const m = line.trim().match(/^(\S+):\s*(.*)$/)
                    if (!m || m[1] === "lo") continue
                    const f = m[2].trim().split(/\s+/)
                    const rx = parseInt(f[0]) || 0
                    const tx = parseInt(f[8]) || 0
                    next[m[1]] = { rx: rx, tx: tx, t: now }
                    if (prev[m[1]]) {
                        const dt = (now - prev[m[1]].t) / 1000
                        if (dt > 0)
                            rates[m[1]] = {
                                down: Math.max(0, (rx - prev[m[1]].rx) / dt),
                                up: Math.max(0, (tx - prev[m[1]].tx) / dt)
                            }
                    }
                }
                root._netPrev = next
                root.netRates = rates
            }
        }
    }

    function fmtRate(b) {
        return b < 1024 ? Math.round(b) + " B/s"
             : b < 1048576 ? (b / 1024).toFixed(b < 102400 ? 1 : 0) + " K/s"
             : (b / 1048576).toFixed(1) + " M/s"
    }

    function rateText(dev) {
        const r = netRates[dev]
        return r ? "↓ " + fmtRate(r.down) + "  ↑ " + fmtRate(r.up) : ""
    }

    // summed throughput across connected interfaces, for the traffic card
    readonly property var traffic: {
        let down = 0, up = 0, active = false
        for (const d of devices) {
            const r = netRates[d.dev]
            if (r) { down += r.down; up += r.up; active = true }
        }
        return { down: down, up: up, active: active }
    }

    // ---- bluetooth ------------------------------------------------------

    Process {
        id: btController
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null"]
        property bool sawController: false
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("Controller ") === 0) btController.sawController = true
                if (line.trim().indexOf("Powered:") === 0)
                    root.btOn = line.indexOf("yes") !== -1
            }
        }
        onRunningChanged: {
            if (running) sawController = false
            else root.btPresent = sawController
        }
    }

    property var _btPaired: []
    property var _btConn: []
    property bool _btPastMark: false
    Process {
        id: btKnown
        command: ["sh", "-c",
            "bluetoothctl devices Paired 2>/dev/null; " +
            "bluetoothctl devices Trusted 2>/dev/null; echo ===; " +
            "bluetoothctl devices Connected 2>/dev/null"]
        stdout: SplitParser {
            onRead: line => {
                if (line.trim() === "===") { root._btPastMark = true; return }
                const p = line.trim().split(" ")
                if (p[0] !== "Device" || p.length < 3) return
                const d = { mac: p[1], name: p.slice(2).join(" ") }
                if (root._btPastMark) root._btConn.push(d.mac)
                else if (!root._btPaired.some(k => k.mac === d.mac))
                    root._btPaired.push(d)
            }
        }
        onRunningChanged: {
            if (running) {
                root._btPaired = []
                root._btConn = []
                root._btPastMark = false
            } else {
                root.btDevices = root._btPaired.map(d => ({
                    mac: d.mac, name: d.name,
                    connected: root._btConn.indexOf(d.mac) !== -1
                }))
            }
        }
    }

    property var _btAll: []
    Process {
        id: btNewScan
        command: ["sh", "-c",
            "bluetoothctl --timeout 8 scan on >/dev/null 2>&1; " +
            "bluetoothctl devices 2>/dev/null"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.trim().split(" ")
                if (p[0] === "Device" && p.length >= 3)
                    root._btAll.push({ mac: p[1], name: p.slice(2).join(" ") })
            }
        }
        onRunningChanged: {
            if (running) {
                root._btAll = []
            } else {
                const paired = root.btDevices.map(d => d.mac)
                root.btFound = root._btAll.filter(d =>
                    paired.indexOf(d.mac) === -1
                    && !/^([0-9A-F]{2}-){5}[0-9A-F]{2}$/i.test(d.name))
                root.btScanning = false
            }
        }
    }

    function btScan() {
        if (btScanning) return
        btScanning = true
        btFound = []
        btNewScan.running = true
    }

    // headsets may exit non-zero after BlueZ already flipped Connected: yes
    function btToggleDevice(d) {
        if (d.connected)
            run(["bluetoothctl", "disconnect", d.mac], "disconnecting " + d.name + "…")
        else
            run(["sh", "-c", "bluetoothctl connect " + d.mac + "; sleep 1; " +
                 "bluetoothctl info " + d.mac + " | grep -q 'Connected: yes'"],
                "connecting " + d.name + "…")
    }

    function btForget(d) {
        run(["sh", "-c", "bluetoothctl disconnect " + d.mac + " >/dev/null 2>&1; " +
             "bluetoothctl remove " + d.mac], "forgetting " + d.name + "…")
    }

    function btPairNew(d) {
        run(["sh", "-c", "bluetoothctl pair " + d.mac +
             " && bluetoothctl trust " + d.mac +
             " && bluetoothctl connect " + d.mac], "pairing " + d.name + "…")
        btFound = btFound.filter(f => f.mac !== d.mac)
    }
}

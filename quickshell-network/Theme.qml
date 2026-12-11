pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Minimal copy of the bar's Theme singleton: live palette from colors.ini,
// so the network window follows the wallpaper theming.
Singleton {
    id: root

    // config root = parent of this app dir — derived, never hardcoded
    readonly property string configDir: {
        let sd = String(Quickshell.shellDir ?? "")
        if (sd.startsWith("file://"))
            sd = sd.slice(7)
        return sd.substring(0, sd.lastIndexOf("/"))
    }

    property color bg: "#0d1117"
    property color altbg: "#161b22"
    property color fg: "#c9d1d9"
    property color accent: "#58a6ff"
    property color green: "#8b949e"
    property color alert: "#f85149"
    property color disabled: "#484f58"

    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    // Match the bar's popup chrome knob: Commands/Calendar/Weather size
    // every dimension through Theme.ps(), so this popup reads the same file.
    property real popupFontScale: 1.5
    readonly property string popupScaleFile: root.configDir + "/popup-scale"
    FileView {
        path: root.popupScaleFile
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}   // absent = keep the 1.5 default
        onLoaded: {
            const v = parseFloat(text())
            if (!isNaN(v))
                root.popupFontScale = Math.min(Math.max(v, 0.7), 2.0)
        }
    }
    function ps(px) { return Math.round(px * popupFontScale) }

    // Same bar-height inputs as the bar Theme, used to sit just below it
    // like a Popout anchored to a bar module.
    property int barHeight: 42
    property real barUserScale: 1.0
    readonly property int effectiveBarHeight: Math.max(barHeight,
        Math.round(26 * barUserScale) + 12)

    FileView {
        path: root.configDir + "/bar-height"
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}
        onLoaded: {
            const v = parseInt(text())
            if (!isNaN(v))
                root.barHeight = Math.min(Math.max(v, 32), 80)
        }
    }
    FileView {
        path: root.configDir + "/bar-scale"
        watchChanges: true
        onFileChanged: reload()
        onLoadFailed: {}
        onLoaded: {
            const v = parseFloat(text())
            if (!isNaN(v))
                root.barUserScale = Math.min(Math.max(v, 0.7), 2.0)
        }
    }

    // Popout uses a transparent fullscreen catcher only with a compositor;
    // otherwise it degrades to card-only. Mirror that probe locally so this
    // process doesn't instantiate the bar's Sys/Notifications singletons.
    property bool composited: true
    Process {
        command: ["sh", "-c",
            "pgrep -x picom >/dev/null && echo comp || echo nocomp"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.composited = text.trim() !== "nocomp"
        }
    }

    FileView {
        path: root.configDir + "/colors.ini"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseIni(text())
    }

    function parseIni(t) {
        const map = {}
        for (const line of t.split("\n")) {
            const m = line.match(/^\s*([A-Za-z-]+)\s*=\s*(#[0-9a-fA-F]{3,8})/)
            if (m)
                map[m[1]] = m[2]
        }
        if (map["background"]) bg = map["background"]
        if (map["background-alt"]) altbg = map["background-alt"]
        if (map["foreground"]) fg = map["foreground"]
        if (map["primary"]) accent = map["primary"]
        if (map["secondary"]) green = map["secondary"]
        if (map["alert"]) alert = map["alert"]
        if (map["disabled"]) disabled = map["disabled"]
    }
}

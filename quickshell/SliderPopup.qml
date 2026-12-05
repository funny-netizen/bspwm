import QtQuick
import Quickshell
import Quickshell.Io

// Desktop tweaks popup — the reference implementation of the popup sizing
// rule: EVERY pixel value goes through Theme.ps() = round(N * popupFontScale).
// Sliders apply live through bspc; releasing persists the value into
// bspwmrc (or the bar-height/bar-scale state files) so it survives restarts.
// Kept separate from the layout picker: click the layout button's right
// side, right-click an empty stretch of the bar, or use `ipc call tweaks`.
Popout {
    id: root

    cardWidth: Theme.ps(266)
    cardHeight: col.implicitHeight + 2 * cardPadding

    // current bspwm settings, re-read on every open
    property int gap: 8
    property int borderW: 4
    property real split: 0.5

    onVisibleChanged: if (visible) cfgRead.running = true

    function toggle(): void { root.visible = !root.visible }

    // scriptable open/close: qs -p ~/.config/bspwm/quickshell ipc call tweaks toggle
    IpcHandler {
        target: "tweaks"
        function toggle(): void { root.toggle() }
    }

    Process {
        id: cfgRead
        command: ["sh", "-c",
            "for k in window_gap border_width split_ratio; do " +
            "printf '%s=%s\\n' \"$k\" \"$(bspc config $k)\"; done"]
        stdout: SplitParser {
            onRead: line => {
                const i = line.indexOf("=")
                const k = line.slice(0, i), v = line.slice(i + 1).trim()
                if (k === "window_gap") root.gap = parseInt(v)
                else if (k === "border_width") root.borderW = parseInt(v)
                else if (k === "split_ratio") root.split = parseFloat(v)
            }
        }
    }

    function applyCfg(key, val) {
        Quickshell.execDetached(["bspc", "config", key, String(val)])
    }
    // rewrite the matching bspwmrc line, preserving its whitespace
    function persistCfg(key, val) {
        Quickshell.execDetached(["sed", "-i",
            "s/^\\(bspc config " + key + "[[:space:]]*\\).*/\\1" + val + "/",
            Theme.configDir + "/bspwmrc"])
    }

    component SectionLabel: Text {
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.ps(13)
        font.bold: true
        topPadding: Theme.ps(5)
    }

    Column {
        id: col
        anchors.fill: parent
        spacing: Theme.ps(5)

        SectionLabel { text: "Desktop" }

        TweakSlider {
            label: "Window Gap"
            from: 0; to: 40
            value: root.gap
            suffix: " px"
            applyFn: v => root.applyCfg("window_gap", v)
            persistFn: v => root.persistCfg("window_gap", v)
            onCommitted: v => root.gap = v
        }
        TweakSlider {
            label: "Border Width"
            from: 0; to: 12
            value: root.borderW
            suffix: " px"
            applyFn: v => root.applyCfg("border_width", v)
            persistFn: v => root.persistCfg("border_width", v)
            onCommitted: v => root.borderW = v
        }
        TweakSlider {
            label: "Bar Height"
            from: 36; to: 72
            value: Theme.barHeight
            suffix: " px"
            applyFn: v => Theme.barHeight = v
            persistFn: v => Quickshell.execDetached(["sh", "-c",
                "printf '%s\\n' " + v + " > '" + Theme.configDir + "/bar-height'"])
        }
        TweakSlider {
            label: "Element Scale"
            from: 0.7; to: 2.0
            value: Theme.barUserScale
            isInt: false
            suffix: "×"
            applyFn: v => Theme.barUserScale = v
            persistFn: v => Quickshell.execDetached(["sh", "-c",
                "printf '%s\\n' " + v + " > '" + Theme.configDir + "/bar-scale'"])
        }
        TweakSlider {
            label: "Split Ratio"
            from: 0.3; to: 0.7
            value: root.split
            isInt: false
            applyFn: v => root.applyCfg("split_ratio", v)
            persistFn: v => root.persistCfg("split_ratio", v)
            onCommitted: v => root.split = v
        }
        // the one knob that resizes every popup (persisted to popup-scale)
        TweakSlider {
            label: "Popup Scale"
            from: 0.7; to: 2.0
            value: Theme.popupFontScale
            isInt: false
            suffix: "×"
            applyFn: v => Theme.popupFontScale = v
            persistFn: v => Quickshell.execDetached(["sh", "-c",
                "printf '%s\\n' " + v + " > '" + Theme.popupScaleFile + "'"])
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Manual color picker popup: tweak the active palette with HSL sliders and
// save it back through scripts/wallpaper-theme (same pipeline WallpaperPicker
// uses). Singleton so the bar button and the sxhkd hotkey share one instance.
Popout {
    id: root

    cardWidth: Theme.ps(500)
    cardHeight: Theme.ps(680)

    property string wallpaperPath: ""

    // Default to the active theme palette (Theme.qml reads polybar/colors.ini)
    // bg, altbg, fg, border, primary, secondary, alert, disabled
    property var basePalette: [
        Theme.bg, Theme.altbg, Theme.fg, Theme.border,
        Theme.primary, Theme.secondary, Theme.alert, Theme.disabled
    ]

    // adjustment arrays; reassigned whole so QML bindings re-evaluate
    property var hues: basePalette.map(function(c) { return parseColor(c)[0] })
    property var sats: basePalette.map(function(c) { return parseColor(c)[1] })
    property var lights: basePalette.map(function(c) { return parseColor(c)[2] })

    property var names: ["bg", "altbg", "fg", "border", "primary", "secondary", "alert", "disabled"]

    function parseColor(value) {
        const hex = String(value).replace("#", "")
        if (hex.length < 6)
            return [0, 0, 0]
        const n = parseInt(hex.slice(0, 6), 16)
        const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255
        return rgbToHsl(r, g, b)
    }

    function rgbToHsl(r, g, b) {
        r /= 255; g /= 255; b /= 255
        const mx = Math.max(r, g, b), mn = Math.min(r, g, b)
        const l = (mx + mn) / 2
        if (mx === mn) return [0, 0, l]
        const d = mx - mn
        const s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn)
        let h
        if (mx === r) h = ((g - b) / d + (g < b ? 6 : 0))
        else if (mx === g) h = (b - r) / d + 2
        else h = (r - g) / d + 4
        return [h * 60, s, l]
    }

    function hslToHex(h, s, l) {
        h = ((h % 360) + 360) % 360
        s = Math.max(0, Math.min(1, s))
        l = Math.max(0, Math.min(1, l))
        const c = (1 - Math.abs(2 * l - 1)) * s
        const x = c * (1 - Math.abs((h / 60) % 2 - 1))
        const m = l - c / 2
        let r, g, b
        if (h < 60) { r = c; g = x; b = 0 }
        else if (h < 120) { r = x; g = c; b = 0 }
        else if (h < 180) { r = 0; g = c; b = x }
        else if (h < 240) { r = 0; g = x; b = c }
        else if (h < 300) { r = x; g = 0; b = c }
        else { r = c; g = 0; b = x }
        const to = function(v) {
            return Math.round((v + m) * 255).toString(16).padStart(2, "0")
        }
        return "#" + to(r) + to(g) + to(b)
    }

    function paletteColor(i) {
        return hslToHex(hues[i], sats[i], lights[i])
    }

    // depend on all three arrays so the swatches update live
    property var palette: basePalette.map(function(c, i) { return paletteColor(i) })

    function setAdjust(which, i, v) {
        const next = which === "h" ? hues.slice()
                   : which === "s" ? sats.slice() : lights.slice()
        next[i] = v
        if (which === "h") hues = next
        else if (which === "s") sats = next
        else lights = next
    }

    function resetColor(i) {
        const c = parseColor(basePalette[i])
        setAdjust("h", i, c[0]); setAdjust("s", i, c[1]); setAdjust("l", i, c[2])
    }

    function loadCurrent() { readCurrentWallpaper.running = true }

    function toggle() {
        if (!visible) loadCurrent()
        visible = !visible
    }

    function open(anchor) {
        if (anchor) anchorItem = anchor
        loadCurrent()
        visible = true
    }

    function loadWallpaper(path) {
        wallpaperPath = path
        if (path) {
            basePalette = [Theme.bg, Theme.altbg, Theme.fg, Theme.border,
                           Theme.primary, Theme.secondary, Theme.alert, Theme.disabled]
            visible = true
        }
    }

    property bool pendingSave: false

    function savePalette() {
        if (!wallpaperPath) {
            // loadCurrent() is async — wait for it before calling the
            // theming script, which rejects an empty image path
            pendingSave = true
            loadCurrent()
            return
        }
        applyPalette()
    }

    function applyPalette() {
        const p = palette.map(function(c) { return c })
        const ansi = p.slice()
        while (ansi.length < 16) ansi.push(p[0])
        Quickshell.execDetached(
            [Theme.configDir + "/scripts/wallpaper-theme", wallpaperPath]
                .concat(p).concat(ansi))
        visible = false
    }

    // current wallpaper, re-read on every open so the preview is never empty
    Process {
        id: readCurrentWallpaper
        command: ["sh", "-c", "cat \"$HOME/.cache/bspwm/current_wallpaper\" 2>/dev/null || true"]
        stdout: SplitParser {
            onRead: line => {
                const p = line.trim()
                if (p && p !== root.wallpaperPath)
                    root.wallpaperPath = p
            }
        }
        onRunningChanged: {
            if (!running && root.pendingSave) {
                root.pendingSave = false
                root.applyPalette()
            }
        }
    }

    IpcHandler {
        target: "colorpicker"
        function toggle(): void { root.toggle() }
        function load(path: string): void { root.loadWallpaper(path) }
    }

    // scrollable body — 8 HSL rows don't fit a sane popup height
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Theme.ps(12)
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight

        Column {
            id: col
            width: parent.width
            spacing: Theme.ps(10)

            // --- preview ---
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.ps(200)
                height: Theme.ps(110)
                radius: Theme.ps(5)
                color: Theme.altbg
                clip: true

                Image {
                    anchors.fill: parent
                    source: root.wallpaperPath ? "file://" + root.wallpaperPath : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Text {
                    anchors.fill: parent
                    visible: !root.wallpaperPath
                    text: "No wallpaper loaded"
                    font.pixelSize: Theme.ps(12)
                    font.family: Theme.fontFamily
                    color: Qt.alpha(Theme.fg, 0.6)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // --- palette swatches ---
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.ps(5)

                Repeater {
                    model: 8
                    delegate: Rectangle {
                        width: Theme.ps(52)
                        height: Theme.ps(36)
                        radius: Theme.ps(4)
                        color: root.palette[index]

                        Text {
                            anchors.fill: parent
                            text: root.names[index]
                            font.pixelSize: Theme.ps(10)
                            font.family: Theme.fontFamily
                            color: Theme.fg
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            // --- HSL controls ---
            Repeater {
                model: 8
                delegate: Item {
                    width: parent.width
                    height: Theme.ps(64)

                    Row {
                        anchors.fill: parent
                        spacing: Theme.ps(8)

                        Text {
                            width: Theme.ps(100)
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.names[index]
                            font.pixelSize: Theme.ps(12)
                            font.family: Theme.fontFamily
                            color: Theme.fg
                        }

                        Column {
                            width: parent.width - Theme.ps(156)
                            spacing: 0

                            ColorSlider {
                                from: 0; to: 360
                                value: root.hues[index]
                                displayText: "H " + Math.round(root.hues[index])
                                onChanged: function(v) { root.setAdjust("h", index, v) }
                            }
                            ColorSlider {
                                from: 0; to: 1
                                value: root.sats[index]
                                displayText: "S " + Math.round(root.sats[index] * 100) + "%"
                                onChanged: function(v) { root.setAdjust("s", index, v) }
                            }
                            ColorSlider {
                                from: 0; to: 1
                                value: root.lights[index]
                                displayText: "L " + Math.round(root.lights[index] * 100) + "%"
                                onChanged: function(v) { root.setAdjust("l", index, v) }
                            }
                        }

                        Rectangle {
                            width: Theme.ps(38)
                            height: Theme.ps(38)
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.ps(4)
                            color: resetMa.containsMouse ? Qt.alpha(Theme.fg, 0.16)
                                                         : Qt.alpha(Theme.fg, 0.07)
                            Text {
                                anchors.fill: parent
                                text: "↺"
                                font.pixelSize: Theme.ps(14)
                                font.family: Theme.fontFamily
                                color: Theme.fg
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                            MouseArea {
                                id: resetMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.resetColor(index)
                            }
                        }
                    }
                }
            }

            // --- save ---
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Theme.ps(180)
                height: Theme.ps(42)
                radius: Theme.ps(5)
                color: saveMa.containsMouse ? Qt.alpha(Theme.accent, 0.85) : Theme.accent

                Text {
                    anchors.fill: parent
                    text: "Save Palette"
                    font.pixelSize: Theme.ps(13)
                    font.family: Theme.fontFamily
                    color: Theme.bg
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                MouseArea {
                    id: saveMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.savePalette()
                }
            }
        }
    }

    // --- scrollbar (QtQuick.Controls isn't available in quickshell) ---
    Rectangle {
        id: scrollbar
        anchors.right: parent.right
        anchors.rightMargin: Theme.ps(4)
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: Theme.ps(12)
        anchors.bottomMargin: Theme.ps(12)
        width: Theme.ps(7)
        radius: width / 2
        color: Qt.alpha(Theme.fg, 0.12)
        visible: flick.contentHeight > flick.height

        Rectangle {
            id: thumb
            width: parent.width
            height: Math.max(Theme.ps(30),
                             parent.height * flick.height / flick.contentHeight)
            y: (parent.height - height)
               * (flick.contentY / Math.max(1, flick.contentHeight - flick.height))
            radius: parent.radius
            color: Theme.accent
        }

        MouseArea {
            anchors.fill: parent
            function scrollTo(y) {
                const t = Math.max(0, Math.min(1,
                    (y - thumb.height / 2) / Math.max(1, parent.height - thumb.height)))
                flick.contentY = t * Math.max(0, flick.contentHeight - flick.height)
            }
            onPressed: scrollTo(mouseY)
            onPositionChanged: if (pressed) scrollTo(mouseY)
        }
    }
}

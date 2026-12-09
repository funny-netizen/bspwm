pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "palettes.js" as Palettes

// Manual color picker popup: tweak the active palette with HSL sliders and
// save it back through scripts/wallpaper-theme (same pipeline WallpaperPicker
// uses). Singleton so the bar button and the sxhkd hotkey share one instance.
Popout {
    id: root

    // Keep the picker comfortable at larger popup scales and clamp it to the
    // screen area below its bar anchor. The editor content remains scrollable.
    readonly property real screenWidth: Quickshell.screens.length
        ? Quickshell.screens[0].width : 1920
    readonly property real screenHeight: Quickshell.screens.length
        ? Quickshell.screens[0].height : 1080
    readonly property real availableHeight: Math.max(Theme.ps(280),
        screenHeight - (anchorItem
            ? anchorItem.mapToGlobal(0, 0).y + anchorItem.height
            : Theme.ps(24)) - Theme.ps(16))
    cardWidth: Math.min(Theme.ps(460), screenWidth - Theme.ps(24))
    cardHeight: Math.min(Theme.ps(620), availableHeight)

    property string wallpaperPath: ""

    // Default to the active theme palette (Theme.qml reads colors.ini)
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

    // Alphabetical ready-made palettes (Catppuccin flavors, Dracula, Nord,
    // Tokyo Night). Each carries 8 semantic colors + upstream ANSI16.
    readonly property var presets: Palettes.presets

    // Preset ANSI16 is kept only while the palette is untouched. Slider edits
    // clear it so a custom palette never ships an unrelated ANSI table.
    property var ansi16: []
    property string selectedPresetId: ""
    // PalettePicker is instantiated by the bar's ColorButton (like LayoutPicker
    // owns its picker); set once so the button below can open that instance.
    property var palettePicker: null

    // While a ColorSlider owns the mouse, Flickable must not scroll: the
    // popup (box) stays put even if the pointer wobbles vertically.
    property bool sliderDragging: false
    property real sliderStartScrollY: 0

    function sliderDragStarted() {
        if (!root.sliderDragging) {
            root.sliderStartScrollY = flick.contentY
            flick.cancelFlick()
        }
        root.sliderDragging = true
    }

    function sliderDragEnded() {
        root.sliderDragging = false
        if (flick.contentY !== root.sliderStartScrollY)
            flick.contentY = root.sliderStartScrollY
    }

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

    // Depend on all three adjustment arrays so each color tile updates live.
    property var palette: basePalette.map(function(c, i) { return paletteColor(i) })

    function contrastingText(i) {
        const n = parseInt(String(palette[i]).replace("#", "").slice(0, 6), 16)
        const r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255
        return (r * 299 + g * 587 + b * 114) / 1000 > 145 ? Theme.bg : Theme.fg
    }

    function setAdjust(which, i, v) {
        const next = which === "h" ? hues.slice()
                   : which === "s" ? sats.slice() : lights.slice()
        next[i] = v
        if (which === "h") hues = next
        else if (which === "s") sats = next
        else lights = next
        // Any manual edit makes this a custom palette: the preset ANSI16 no
        // longer matches, so fall back to padding the semantic colors.
        ansi16 = []
        selectedPresetId = ""
    }

    function resetColor(i) {
        const c = parseColor(basePalette[i])
        setAdjust("h", i, c[0]); setAdjust("s", i, c[1]); setAdjust("l", i, c[2])
    }

    // Load a preset into the editable controls. PalettePicker uses
    // applyPresetById() to persist it immediately before returning here.
    function loadPreset(preset) {
        if (!preset || !preset.semantic || preset.semantic.length !== 8)
            return
        basePalette = preset.semantic.slice()
        const nextH = basePalette.map(function(c) { return parseColor(c)[0] })
        const nextS = basePalette.map(function(c) { return parseColor(c)[1] })
        const nextL = basePalette.map(function(c) { return parseColor(c)[2] })
        hues = nextH
        sats = nextS
        lights = nextL
        ansi16 = (preset.ansi16 && preset.ansi16.length === 16)
                 ? preset.ansi16.slice() : []
        selectedPresetId = preset.id
    }

    function loadPresetById(id) {
        const preset = Palettes.find(id)
        if (preset) loadPreset(preset)
    }

    // Convenience for IPC/tests: load a preset and apply it in one step.
    function applyPresetById(id) {
        loadPresetById(id)
        if (selectedPresetId) savePalette()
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
        let ansi
        if (ansi16.length === 16) {
            ansi = ansi16.slice()
        } else {
            // Custom palette: preserve the old padded-ANSI behavior.
            ansi = p.slice()
            while (ansi.length < 16) ansi.push(p[0])
        }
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
        function preset(id: string): void { root.loadPresetById(id) }
        function applyPreset(id: string): void { root.applyPresetById(id) }
    }

    // scrollable body — 8 HSL rows don't fit a sane popup height
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Theme.ps(12)
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight
        // A slider owns the pointer during a drag: lock scrolling so the
        // popup box stays still even when the pointer moves vertically.
        interactive: !root.sliderDragging
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        Column {
            id: col
            width: parent.width
            spacing: Theme.ps(10)

            // --- header: wallpaper preview on the left, save on the right ---
            Item {
                id: header
                width: parent.width
                height: Theme.ps(110)

                Rectangle {
                    id: wallpaperPreview
                    anchors.left: parent.left
                    anchors.top: parent.top
                    width: Math.max(Theme.ps(80), Math.min(Theme.ps(200),
                        parent.width - saveBtn.width - Theme.ps(8)))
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

                Rectangle {
                    id: saveBtn
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.ps(12)
                    width: Math.min(Theme.ps(180), parent.width * 0.44)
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

                Rectangle {
                    id: paletteBtn
                    anchors.top: saveBtn.bottom
                    anchors.topMargin: Theme.ps(8)
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.ps(12)
                    width: saveBtn.width
                    height: Theme.ps(42)
                    radius: Theme.ps(5)
                    color: palettesMa.containsMouse ? Qt.alpha(Theme.fg, 0.16)
                                                    : Qt.alpha(Theme.fg, 0.08)
                    border.width: 1
                    border.color: Qt.alpha(Theme.accent, 0.5)

                    Text {
                        anchors.fill: parent
                        text: "Select Palettes"
                        font.pixelSize: Theme.ps(12)
                        font.family: Theme.fontFamily
                        color: Theme.fg
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    MouseArea {
                        id: palettesMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (!root.palettePicker) return
                            const picker = root.palettePicker
                            root.visible = false
                            Qt.callLater(function() { picker.open() })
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
                        anchors.rightMargin: Theme.ps(12)
                        spacing: Theme.ps(8)

                        Rectangle {
                            width: Theme.ps(100)
                            height: Theme.ps(44)
                            anchors.verticalCenter: parent.verticalCenter
                            radius: Theme.ps(4)
                            color: root.palette[index]
                            border.width: 1
                            border.color: Qt.alpha(Theme.fg, 0.2)

                            Column {
                                anchors.fill: parent
                                anchors.margins: Theme.ps(3)
                                spacing: Theme.ps(1)

                                Text {
                                    width: parent.width
                                    text: root.names[index]
                                    font.pixelSize: Theme.ps(11)
                                    font.bold: true
                                    font.family: Theme.fontFamily
                                    color: root.contrastingText(index)
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                Text {
                                    width: parent.width
                                    text: root.palette[index].toUpperCase()
                                    font.pixelSize: Theme.ps(8)
                                    font.family: Theme.fontFamily
                                    color: root.contrastingText(index)
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }

                        Column {
                            width: parent.width - Theme.ps(156)
                            spacing: 0

                            ColorSlider {
                                from: 0; to: 360
                                wheelStep: 3
                                value: root.hues[index]
                                displayText: "H " + Math.round(root.hues[index])
                                onChanged: function(v) { root.setAdjust("h", index, v) }
                                onDragStarted: root.sliderDragStarted()
                                onDragEnded: root.sliderDragEnded()
                            }
                            ColorSlider {
                                from: 0; to: 1
                                value: root.sats[index]
                                displayText: "S " + Math.round(root.sats[index] * 100) + "%"
                                onChanged: function(v) { root.setAdjust("s", index, v) }
                                onDragStarted: root.sliderDragStarted()
                                onDragEnded: root.sliderDragEnded()
                            }
                            ColorSlider {
                                from: 0; to: 1
                                value: root.lights[index]
                                displayText: "L " + Math.round(root.lights[index] * 100) + "%"
                                onChanged: function(v) { root.setAdjust("l", index, v) }
                                onDragStarted: root.sliderDragStarted()
                                onDragEnded: root.sliderDragEnded()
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

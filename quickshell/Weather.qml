import QtQuick
import Quickshell
import Quickshell.Io

// Weather: condition glyph + temperature from wttr.in (no API key),
// refreshed every 30 minutes. Click for the 3-day forecast card — same
// fetch, no extra requests. Hidden until the first successful fetch, so
// an offline boot just shows no weather.
//
// Location: by default wttr.in locates by IP — which reports the VPN exit
// node's weather when a VPN is up. Pin it by writing a city/zip to
// ~/.config/bspwm/weather-location (plain text, e.g. "Cleveland" or 44101).
//
// Units: auto — imperial locales get °F/mph, everyone else °C/km/h.
// Override with "c", "r" (Réaumur), "f" or "k" (Kelvin) in
// ~/.config/bspwm/weather-units. Configure via right-click → WeatherSettings.
BarModule {
    id: root

    visible: temp !== ""

    property string temp: ""
    property int code: 113

    property string unitsOverride: ""
    // "" = follow the region: imperial locales get °F/mph, others °C/km/h.
    readonly property string effectiveUnit: ["c", "r", "f", "k"].indexOf(unitsOverride) !== -1
        ? unitsOverride
        : (Qt.locale().measurementSystem !== Locale.MetricSystem ? "f" : "c")

    // wttr.in gives Celsius and Fahrenheit; derive Réaumur and Kelvin from C.
    function convert(celsius, fahrenheit) {
        const c = parseFloat(celsius)
        const f = parseFloat(fahrenheit)
        if (isNaN(c) || isNaN(f)) return ""
        switch (root.effectiveUnit) {
            case "f": return Math.round(f)
            case "r": return Math.round(c * 0.8)
            case "k": return Math.round(c + 273.15)
            default:  return Math.round(c)
        }
    }

    function windOf(cond) {
        if (root.effectiveUnit === "f")
            return cond.windspeedMiles ? cond.windspeedMiles + "mph" : ""
        return cond.windspeedKmph ? cond.windspeedKmph + "km/h" : ""
    }

    function unitSymbol() {
        switch (root.effectiveUnit) {
            case "f": return "°F"
            case "r": return "°R"
            case "k": return "°K"
            default:  return "°C"
        }
    }

    FileView {
        path: Theme.configDir + "/weather-units"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.unitsOverride = text().trim().toLowerCase()
        onLoadFailed: root.unitsOverride = "" // file removed → back to auto
    }

    // pin/unpin location → refetch right away instead of waiting 30 min
    // (deleting the file lands in loadFailed, so cover both paths)
    FileView {
        path: Theme.configDir + "/weather-location"
        watchChanges: true
        onFileChanged: {
            reload()
            fetch.running = false
            fetch.running = true
        }
        onLoadFailed: {
            fetch.running = false
            fetch.running = true
        }
    }

    property var lastJson: null
    onEffectiveUnitChanged: if (lastJson) parse(lastJson)

    // WWO condition codes → a handful of glyph buckets
    function glyphFor(c) {
        if ([200, 386, 389, 392, 395].indexOf(c) !== -1) return "󰖓"
        if ([179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335,
             338, 350, 368, 371, 374, 377].indexOf(c) !== -1) return "󰖘"
        if ([143, 248, 260].indexOf(c) !== -1) return "󰖑"
        if (c === 113) return "󰖙"
        if (c === 116) return "󰖕"
        if (c === 119 || c === 122) return "󰖐"
        return "󰖗"  // everything else in WWO's table is some kind of rain
    }

    icon: glyphFor(code)
    iconColor: Theme.yellow
    label: temp + (temp ? unitSymbol() : "")

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            WeatherSettings.toggle()
        else
            forecast.visible = !forecast.visible
    }

    WeatherPopup {
        id: forecast
        anchorItem: root
    }

    property string _buf: ""
    Process {
        id: fetch
        command: ["sh", "-c",
            "LOC=$(tr -d '\\n' < \"" + Theme.configDir + "/weather-location\" 2>/dev/null | tr ' ' '+'); " +
            "curl -sf -m 10 \"https://wttr.in/${LOC}?format=j1\""]
        running: true
        stdout: SplitParser {
            onRead: line => root._buf += line
        }
        onRunningChanged: {
            if (running) {
                root._buf = ""
            } else {
                try {
                    root.parse(JSON.parse(root._buf))
                } catch (e) {
                    retry.start() // network hiccup — try again soon
                }
            }
        }
    }

    function parse(j) {
        lastJson = j
        const c = j.current_condition[0]
        temp = convert(c.temp_C, c.temp_F)
        code = parseInt(c.weatherCode) || 113
        forecast.condition = c.weatherDesc?.[0]?.value ?? ""
        const a = j.nearest_area?.[0]
        forecast.place = a ? [a.areaName?.[0]?.value,
                              a.region?.[0]?.value || a.country?.[0]?.value]
                              .filter(Boolean).join(", ") : ""
        forecast.feels = convert(c.FeelsLikeC, c.FeelsLikeF)
        forecast.wind = windOf(c)

        const days = []
        const names = ["today", "tomorrow"]
        for (let i = 0; i < Math.min(3, (j.weather ?? []).length); i++) {
            const d = j.weather[i]
            const noon = d.hourly?.[4] ?? d.hourly?.[0] ?? {}
            let rain = 0
            for (const h of d.hourly ?? [])
                rain = Math.max(rain, parseInt(h.chanceofrain) || 0)
            days.push({
                label: names[i] ?? new Date(d.date + "T12:00").toLocaleDateString(Qt.locale(), "ddd"),
                glyph: glyphFor(parseInt(noon.weatherCode) || 113),
                hi: convert(d.maxtempC, d.maxtempF) || "?",
                lo: convert(d.mintempC, d.mintempF) || "?",
                rain: rain
            })
        }
        forecast.days = days
    }

    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: true
        onTriggered: { fetch.running = false; fetch.running = true }
    }
    Timer {
        id: retry
        interval: 3 * 60 * 1000
        onTriggered: { fetch.running = false; fetch.running = true }
    }
}

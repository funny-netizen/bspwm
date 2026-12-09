import QtQuick
import Quickshell
import Quickshell.Io

// Managed window (not PopupWindow) so the location field can receive keyboard
// focus. bspwmrc pins the "QuickshellMenu" title floating/above/borderless and
// focuses it on map; a fresh window per open (see WeatherSettings.qml) makes
// every invocation a new map.
FloatingWindow {
    id: root

    signal dismissed()

    readonly property bool catcher: Sys.composited
    readonly property string locPath: Theme.configDir + "/weather-location"
    readonly property string unitPath: Theme.configDir + "/weather-units"

    property string location: ""
    property string unit: ""   // "", c, r, f, k — "" means follow locale

    readonly property var units: [
        { id: "",   label: "auto" },
        { id: "c",  label: "°C" },
        { id: "r",  label: "°R" },
        { id: "f",  label: "°F" },
        { id: "k",  label: "°K" }
    ]

    FileView {
        path: root.locPath
        onLoaded: {
            root.location = text().trim()
            locField.text = root.location
        }
        onLoadFailed: {
            root.location = ""
            locField.text = ""
        }
    }

    FileView {
        path: root.unitPath
        onLoaded: root.unit = text().trim().toLowerCase()
        onLoadFailed: root.unit = ""
    }

    // Writes are owned by the WeatherSettings singleton so closing this
    // window cannot kill an in-flight write (see WeatherSettings.qml).
    function save() {
        WeatherSettings.save(root.locPath, locField.text.trim(),
                             root.unitPath, root.unit)
        root.dismissed()
    }

    title: "QuickshellMenu"
    color: catcher ? "transparent" : Theme.bg
    implicitWidth: catcher ? (Quickshell.screens.length ? Quickshell.screens[0].width : 1920) : Theme.ps(360)
    implicitHeight: catcher ? (Quickshell.screens.length ? Quickshell.screens[0].height : 1080) : Theme.ps(244)
    visible: true

    Rectangle {
        anchors.fill: parent
        visible: root.catcher
        color: Qt.rgba(0, 0, 0, 0.45)
        MouseArea { anchors.fill: parent; onClicked: root.dismissed() }
    }

    Rectangle {
        id: card
        width: Theme.ps(360)
        height: Theme.ps(244)
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        radius: Theme.ps(9)
        color: Theme.bg
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.4)

        transform: Translate { id: slide; x: 0 }
        ParallelAnimation {
            id: enterAnim
            NumberAnimation { target: slide; property: "x"; from: 24; to: 0
                              duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: 180 }
        }
        Component.onCompleted: enterAnim.start()

        MouseArea { anchors.fill: parent }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.ps(12)
            spacing: Theme.ps(8)

            // ---- header ----
            Item {
                width: parent.width
                height: Theme.ps(20)
                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰖝  Weather settings"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(12)
                    font.bold: true
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "×"
                    color: Qt.alpha(Theme.fg, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(15)
                    MouseArea { anchors.fill: parent; onClicked: root.dismissed() }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(Theme.fg, 0.12)
            }

            Text {
                text: "LOCATION  ·  city / zip / airport"
                color: Qt.alpha(Theme.fg, 0.55)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(10)
            }

            Rectangle {
                width: parent.width
                height: Theme.ps(32)
                color: Theme.altbg
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.35)
                radius: Theme.ps(5)

                Text {
                    anchors.fill: parent
                    anchors.margins: Theme.ps(7)
                    verticalAlignment: Text.AlignVCenter
                    text: "auto · detect by IP / region"
                    color: Qt.alpha(Theme.fg, 0.3)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(11)
                    visible: !locField.text
                }

                TextInput {
                    id: locField
                    anchors.fill: parent
                    anchors.margins: Theme.ps(7)
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(11)
                    selectByMouse: true
                    focus: true
                    Keys.onReturnPressed: root.save()
                    Keys.onEscapePressed: root.dismissed()
                }
            }

            Text {
                text: "UNITS"
                color: Qt.alpha(Theme.fg, 0.55)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(10)
            }

            Row {
                width: parent.width
                spacing: Theme.ps(6)
                Repeater {
                    model: root.units
                    Rectangle {
                        width: (parent.width - (root.units.length - 1) * parent.spacing) / root.units.length
                        height: Theme.ps(30)
                        radius: Theme.ps(5)
                        color: root.unit === modelData.id ? Theme.accent : Theme.altbg
                        border.width: 1
                        border.color: root.unit === modelData.id ? Theme.accent : Qt.alpha(Theme.fg, 0.15)
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: root.unit === modelData.id ? Theme.bg : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(10)
                            font.bold: root.unit === modelData.id
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.unit = modelData.id
                        }
                    }
                }
            }

            Item { width: 1; height: 1 }

            Row {
                anchors.right: parent.right
                spacing: Theme.ps(8)

                Rectangle {
                    width: Theme.ps(72); height: Theme.ps(28)
                    radius: Theme.ps(5)
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Theme.fg, 0.2)
                    Text {
                        anchors.centerIn: parent
                        text: "Reset"
                        color: Qt.alpha(Theme.fg, 0.7)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(10)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: { locField.text = ""; root.unit = "" }
                    }
                }

                Rectangle {
                    width: Theme.ps(72); height: Theme.ps(28)
                    radius: Theme.ps(5)
                    color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: "Save"
                        color: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(10)
                        font.bold: true
                    }
                    MouseArea { anchors.fill: parent; onClicked: root.save() }
                }
            }
        }

        Keys.onEscapePressed: root.dismissed()
    }
}

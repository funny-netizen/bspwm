import QtQuick

// CPU / RAM / GPU / VRAM as color-coded usage blocks. Click anywhere on
// the module to slide out every bar's percentage; click again to hide it.
// Battery on laptops (hidden when none) stays as plain text.
BarModule {
    id: root
    interactive: false
    color: "transparent"

    // click anywhere on the module to reveal every bar's percentage at once
    property bool showValues: false
    onClicked: root.showValues = !root.showValues

    // dim dot — keeps "RAM 15% / 19%" from scanning as a fraction
    component Sep: Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "·"
        color: Qt.alpha(Theme.fg, 0.3)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
    }

    component Seg: Row {
        property string tag: ""
        property string icon: ""
        property color tagColor
        property string value
        property color valueColor: Theme.fg
        spacing: Math.round(5 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter

        Text {
            visible: parent.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: parent.icon
            color: parent.tagColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.iconSize
            Behavior on color { ColorAnimation { duration: 250 } }
        }
        Text {
            visible: parent.tag !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: parent.tag
            color: parent.tagColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Behavior on color { ColorAnimation { duration: 250 } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.value
            color: parent.valueColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Behavior on color { ColorAnimation { duration: 250 } }
        }
    }

    // no text by default: just a filled block. CPU+RAM use the primary
    // accent and GPU+VRAM the secondary, so the four bars read as two
    // pairs instead of four unrelated colors. Only >90% turns red.
    component UsageBar: Item {
        property real value: 0
        property color barColor: Theme.accent
        property bool showLabel: false
        readonly property bool warning: value > 90

        readonly property int barW: Math.round(40 * Theme.barScale)
        readonly property int gap: Math.round(6 * Theme.barScale)

        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(12 * Theme.barScale)
        width: barW + (showLabel ? gap + label.implicitWidth : 0)
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

        Rectangle {
            width: barW
            height: parent.height
            radius: 3
            color: Qt.alpha(Theme.fg, 0.12)
        }

        Rectangle {
            id: fill
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: parent.height
            radius: 3
            width: Math.min(Math.max(value, 0), 100) / 100 * barW
            color: warning ? Theme.red : barColor
            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuad } }
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Text {
            id: label
            anchors.left: parent.left
            anchors.leftMargin: barW + gap
            anchors.verticalCenter: parent.verticalCenter
            opacity: showLabel ? 1 : 0
            text: Math.round(value) + "%"
            color: warning ? Theme.red : Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        SequentialAnimation {
            running: warning
            loops: Animation.Infinite
            NumberAnimation { target: fill; property: "opacity"; to: 0.5; duration: 500 }
            NumberAnimation { target: fill; property: "opacity"; to: 1.0; duration: 500 }
        }
    }

    // one Row child so segment spacing is ours, not BarModule's tighter default
    Row {
        spacing: Math.round(10 * Theme.barScale)
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 4
        rightPadding: 4

        UsageBar {
            value: Sys.cpu
            barColor: Theme.primary
            showLabel: root.showValues
        }
        UsageBar {
            value: Sys.mem
            barColor: Theme.primary
            showLabel: root.showValues
        }
        UsageBar {
            value: Sys.gpu
            barColor: Theme.secondary
            showLabel: root.showValues
        }
        UsageBar {
            value: Sys.vram
            barColor: Theme.secondary
            showLabel: root.showValues
        }
        Sep { visible: Sys.hasBattery }
        Seg {
            visible: Sys.hasBattery
            icon: Sys.batteryCharging ? "󰂄"
                : Sys.battery < 15 ? "󰁺"
                : Sys.battery < 40 ? "󰁼"
                : Sys.battery < 80 ? "󰁾"
                : "󰁹"
            tagColor: Sys.batteryCharging ? Theme.green
                : Sys.battery < 15 ? Theme.red
                : Sys.battery < 40 ? Theme.yellow
                : Theme.green
            value: Math.round(Sys.battery) + "%"
            valueColor: !Sys.batteryCharging && Sys.battery < 15 ? Theme.red : Theme.fg
        }
    }
}

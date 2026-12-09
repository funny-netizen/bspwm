import QtQuick

// Small pill switch used for wifi / VPN / bluetooth power.
Rectangle {
    id: root

    property bool on: false
    signal clicked()

    width: 36
    height: 20
    radius: 10
    color: root.on ? Theme.accent : Qt.alpha(Theme.fg, 0.12)
    border.width: 1
    border.color: root.on
        ? Qt.alpha(Theme.accent, 0.5)
        : Qt.alpha(Theme.fg, 0.12)
    Behavior on color { ColorAnimation { duration: 150 } }

    Rectangle {
        x: root.on ? parent.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: root.on ? Theme.bg : Qt.alpha(Theme.fg, 0.7)
        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }
}

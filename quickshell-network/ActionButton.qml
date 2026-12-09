import QtQuick

// Compact text button (rescan / pair new / join).
Rectangle {
    id: root

    property alias text: label.text
    property bool active: false
    signal clicked()

    height: 24
    radius: 7
    color: root.active ? Qt.alpha(Theme.accent, 0.22)
         : hoverMa.containsMouse ? Qt.alpha(Theme.fg, 0.14)
         : Qt.alpha(Theme.fg, 0.07)
    border.width: 1
    border.color: root.active ? Qt.alpha(Theme.accent, 0.35)
         : Qt.alpha(Theme.fg, 0.07)
    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        id: label
        anchors.centerIn: parent
        color: root.active ? Theme.accent : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    MouseArea {
        id: hoverMa
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}

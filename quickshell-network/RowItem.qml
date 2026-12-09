import QtQuick

// Hoverable list row with a thin accent rail when active.
// Content is supplied as children by the caller.
Rectangle {
    id: row

    property bool active: false
    signal clicked(var mouse)

    width: 100
    height: 36
    radius: 9
    color: row.active ? Qt.alpha(Theme.accent, 0.14)
         : ma.containsMouse ? Qt.alpha(Theme.fg, 0.07)
         : "transparent"
    border.width: 1
    border.color: row.active ? Qt.alpha(Theme.accent, 0.22) : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: parent.height - 12
        radius: 1
        color: Theme.accent
        visible: row.active
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => row.clicked(mouse)
    }
}

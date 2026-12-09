import QtQuick
import Quickshell

// The bar window, effectiveBarHeight px tall. bspwm ignores dock struts:
// each Bar syncs monitor top_padding to reserve its space — that sync is
// what re-tiles windows live when the sliders resize the bar.
PanelWindow {
    id: root

    property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.effectiveBarHeight
    color: "transparent"
    // map once, at final size — see Theme.barStateReady
    // Flameshot must be able to paint over everything while it is active.
    visible: Theme.barStateReady && !Sys.screenshotActive

    readonly property int reserved: Theme.effectiveBarHeight
    onReservedChanged: syncPadding()
    Component.onCompleted: syncPadding()
    function syncPadding() {
        Quickshell.execDetached(["bspc", "config", "-m", screen.name,
                                 "top_padding", String(reserved)])
    }

    Rectangle {
        id: panel
        anchors.fill: parent
        anchors.topMargin: 8
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottomMargin: 2

        radius: 10
        color: "transparent"
        border.width: 0
        border.color: "transparent"

        Behavior on color { ColorAnimation { duration: 400 } }
        Behavior on border.color { ColorAnimation { duration: 400 } }

        // right-click empty bar = the layout picker (same popup as the
        // layout button's left click); the desktop-tweaks slider popup is
        // on the button's right click. Declared before the clusters so
        // module mouse areas stack above it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: layoutBtn.pickerVisible = !layoutBtn.pickerVisible
        }

        Row {
            id: leftCluster
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Launcher {}
            Tags {}
            LayoutButton { id: layoutBtn }
            ColorButton {}
        }

        // Clock + Weather, screen-centered (replaces the window title)
        Row {
            id: centerCluster
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Weather {}
            Clock {}
        }

        Row {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Media {}
            Metrics {}
            Volume {}
            Bell {}
            MicMute {}
            CapsLock {}
            Screenshot {}
            Updates {}
            Network {}
            Commands {}
            Tray {}
        }
    }
}

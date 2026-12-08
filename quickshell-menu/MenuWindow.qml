import QtQuick
import Quickshell
import ".."

// Shared chrome for the screen-centered menus (app launcher, power menu).
//
// Deliberately a FloatingWindow instead of Popout: Quickshell's PopupWindow
// is an unmanaged X11 window, so bspwm never routes keyboard focus to it and
// a search field could never be typed into. A managed window is focused when
// it maps, which is why these menus create their window only while open (see
// the Loader in AppLauncher.qml): every open is a fresh map that gets
// keyboard focus, and closing returns focus to the previous window.
//
// bspwmrc pins windows titled "QuickshellMenu" floating, above and borderless.
FloatingWindow {
    id: root

    property real cardWidth: 600
    property real cardHeight: 400
    readonly property real cardPadding: Theme.ps(10)
    // A compositor lets the window span the screen and dim it, so clicking
    // outside the card dismisses. Without one that would be a black screen,
    // so the window shrinks to exactly the card.
    readonly property bool catcher: Sys.composited

    default property alias content: inner.data
    signal dismissed()

    visible: true
    title: "QuickshellMenu"
    color: catcher ? "transparent" : Theme.bg
    implicitWidth: catcher
        ? (Quickshell.screens.length ? Quickshell.screens[0].width : 1920)
        : cardWidth
    implicitHeight: catcher
        ? (Quickshell.screens.length ? Quickshell.screens[0].height : 1080)
        : cardHeight

    Rectangle {
        anchors.fill: parent
        visible: root.catcher
        color: Qt.rgba(0, 0, 0, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: root.dismissed()
        }
    }

    Rectangle {
        id: card

        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        width: root.cardWidth
        height: root.cardHeight
        radius: Theme.ps(9)
        color: Theme.bg
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.4)

        opacity: 1
        transform: Translate { id: slide; y: 0 }

        ParallelAnimation {
            id: enterAnim
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: 140 }
            NumberAnimation { target: slide; property: "y"; from: -10; to: 0
                              duration: 140; easing.type: Easing.OutCubic }
        }
        Component.onCompleted: enterAnim.start()

        // swallow card clicks so they don't dismiss the menu
        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: root.cardPadding
            focus: true
            Keys.onEscapePressed: root.dismissed()
        }
    }
}

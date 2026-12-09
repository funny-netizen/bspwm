import QtQuick
import Quickshell
import ".."

// Toast stack: top-right, above windows, primary screen only.
// Minimalist card with a thin accent edge. The whole stack slides in from
// the right when the first notification arrives and slides back out to the
// right when the last one is gone. focusable: false keeps keyboard input
// reaching apps.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: toastRoot
        property var modelData
        screen: modelData

        anchors {
            top: true
            right: true
        }
        margins {
            top: Theme.ps(18)
            right: Theme.ps(18)
        }
        aboveWindows: true
        focusable: false
        exclusiveZone: 0
        color: "transparent"
        visible: showing && !Sys.screenshotActive

        readonly property bool primary: modelData === Quickshell.screens[0]
        readonly property int cardWidth: Theme.ps(360)
        // short slide: enough to read as motion, not a screen-wide sweep
        readonly property int slideOffset: Theme.ps(16)
        readonly property int maxToasts: 3

        property bool showing: false

        implicitWidth: cardWidth
        // let long messages grow the card instead of truncating them
        implicitHeight: Math.max(Theme.ps(46), col.implicitHeight + Theme.ps(24))

        function slideIn() {
            if (!toastRoot.primary) return
            exitAnim.stop()
            slide.x = toastRoot.slideOffset
            toastRoot.showing = true
            enterAnim.restart()
        }

        function slideOut() {
            if (!toastRoot.primary || !toastRoot.showing) return
            enterAnim.stop()
            exitAnim.restart()
        }

        Component.onCompleted: {
            if (toastRoot.primary && Notifications.active.length > 0)
                Qt.callLater(toastRoot.slideIn)
        }

        Connections {
            target: Notifications
            function onActiveChanged() {
                if (!toastRoot.primary) return
                if (Notifications.active.length > 0) {
                    if (!toastRoot.showing || exitAnim.running)
                        Qt.callLater(toastRoot.slideIn)
                } else {
                    toastRoot.slideOut()
                }
            }
        }

        Item {
            id: frame
            anchors.fill: parent

            transform: Translate { id: slide; x: toastRoot.slideOffset }

            Rectangle {
                id: card
                anchors.fill: parent
                radius: Theme.ps(10)
                color: Qt.alpha(Theme.bg, 0.92)
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.22)

                // faint outer ring: futuristic edge without a heavy glow
                Rectangle {
                    z: -1
                    anchors.fill: parent
                    anchors.margins: -1
                    radius: card.radius + 1
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Theme.accent, 0.07)
                }

                Column {
                    id: col
                    anchors.fill: parent
                    anchors.margins: Theme.ps(12)
                    spacing: Theme.ps(8)

                    // micro header
                    Item {
                        id: header
                        width: col.width
                        height: Theme.ps(22)

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "NOTIFICATIONS"
                            color: Qt.alpha(Theme.accent, 0.8)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(9)
                            font.bold: true
                        }
                        Rectangle {
                            id: clearBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: Theme.ps(46)
                            height: Theme.ps(18)
                            radius: Theme.ps(5)
                            visible: Notifications.active.length > 0
                            color: clearMa.containsMouse
                                ? Qt.alpha(Theme.accent, 0.18)
                                : Qt.alpha(Theme.fg, 0.07)
                            border.width: 1
                            border.color: Qt.alpha(Theme.accent, 0.25)

                            Text {
                                anchors.centerIn: parent
                                text: "Clear"
                                color: clearMa.containsMouse ? Theme.accent : Qt.alpha(Theme.fg, 0.65)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(9)
                                font.bold: true
                            }
                            MouseArea {
                                id: clearMa
                                anchors.fill: parent
                                anchors.margins: -Theme.ps(4)
                                hoverEnabled: true
                                onClicked: Notifications.clear()
                            }
                        }
                    }

                    Rectangle {
                        width: col.width
                        height: 1
                        color: Qt.alpha(Theme.accent, 0.12)
                    }

                    Repeater {
                        model: Notifications.active.slice(0, 3)

                        Rectangle {
                            id: toast
                            required property var modelData
                            width: col.width
                            height: body.implicitHeight + Theme.ps(12)
                            radius: Theme.ps(7)
                            color: toastMa.containsMouse ? Qt.alpha(Theme.fg, 0.10)
                                                         : Qt.alpha(Theme.fg, 0.045)

                            Behavior on color { ColorAnimation { duration: 140 } }

                            // urgency rail
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Theme.ps(2)
                                color: toast.modelData.urgency === 2 ? Theme.alert
                                     : toast.modelData.urgency === 0 ? Qt.alpha(Theme.secondary, 0.4)
                                     : Theme.accent
                            }

                            Column {
                                id: body
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: Theme.ps(12)
                                anchors.rightMargin: Theme.ps(20)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.ps(3)

                                Text {
                                    width: parent.width
                                    text: toast.modelData.summary
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(11)
                                    font.bold: true
                                    wrapMode: Text.Wrap
                                }
                                Text {
                                    width: parent.width
                                    visible: toast.modelData.app !== ""
                                    text: toast.modelData.app.toUpperCase()
                                    color: Qt.alpha(Theme.fg, 0.45)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(9)
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: parent.width
                                    visible: toast.modelData.body !== ""
                                    text: toast.modelData.body
                                    color: Qt.alpha(Theme.fg, 0.62)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(10)
                                    wrapMode: Text.Wrap
                                }
                                Rectangle {
                                    width: parent.width
                                    height: Theme.ps(2)
                                    radius: height / 2
                                    visible: toast.modelData.progress >= 0
                                    color: Qt.alpha(Theme.fg, 0.10)

                                    Rectangle {
                                        width: parent.width * toast.modelData.progress / 100
                                        height: parent.height
                                        radius: height / 2
                                        color: Theme.accent
                                    }
                                }
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Theme.ps(6)
                                visible: toastMa.containsMouse
                                text: "×"
                                color: Qt.alpha(Theme.fg, 0.55)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(11)
                            }

                            MouseArea {
                                id: toastMa
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: Notifications.setHold(toast.modelData.nid, true)
                                onExited: Notifications.setHold(toast.modelData.nid, false)
                                onClicked: Notifications.dismiss(toast.modelData.nid)
                            }
                        }
                    }
                }
            }
        }

        NumberAnimation {
            id: enterAnim
            target: slide
            property: "x"
            to: 0
            duration: 180
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: exitAnim
            target: slide
            property: "x"
            to: toastRoot.slideOffset
            duration: 140
            easing.type: Easing.InCubic
            onFinished: toastRoot.showing = false
        }
    }
}

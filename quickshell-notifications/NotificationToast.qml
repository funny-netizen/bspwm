import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Toast stack: a small top-right X11 panel window (dunst-style), sitting
// just under the bar. focusable: false keeps notify-send from stealing
// keyboard focus.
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
            // X11 panel anchors sit in the work area already reduced by
            // bspwm's top_padding, so no extra bar height here — otherwise
            // the toast lands a whole bar-height below the active window.
            top: Theme.ps(8)
            right: Theme.ps(8)
        }
        aboveWindows: true
        focusable: false
        exclusiveZone: 0
        color: "transparent"

        // primary screen only; other screens just get an invisible window
        visible: Notifications.active.length > 0 && modelData === Quickshell.screens[0]
        implicitWidth: Theme.ps(300)
        implicitHeight: Math.min(col.implicitHeight + Theme.ps(16), Theme.ps(400))

        // bspwm stacks managed clients above _NET_WM_WINDOW_TYPE_DOCK windows,
        // so aboveWindows alone loses to a window mapped later. Re-raise the
        // toast when it appears and whenever focus moves between clients.
        function raiseToast() {
            if (!toastRoot.visible) return
            Quickshell.execDetached([Theme.configDir + "/scripts/raise-notification-toast",
                String(Math.round(toastRoot.width)), String(Math.round(toastRoot.height))])
        }
        onVisibleChanged: if (toastRoot.visible) Qt.callLater(raiseToast)
        Connections {
            target: Notifications
            function onActiveChanged() {
                if (Notifications.active.length > 0) toastRoot.raiseToast()
            }
        }

        Process {
            running: modelData === Quickshell.screens[0]
            command: ["bspc", "subscribe", "node_focus", "node_stack"]
            stdout: SplitParser { onRead: () => toastRoot.raiseToast() }
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: Theme.ps(9)
            color: Theme.bg
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.4)

            Column {
                id: col
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.ps(8)
                spacing: Theme.ps(6)

                // header + clear-all button
                Item {
                    width: col.width
                    height: Theme.ps(12)

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifications"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(8)
                        font.bold: true
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "clear"
                        color: clearMa.containsMouse ? Theme.red
                                                    : Qt.alpha(Theme.fg, 0.6)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(7)
                        MouseArea {
                            id: clearMa
                            anchors.fill: parent
                            anchors.margins: -Theme.ps(3)
                            hoverEnabled: true
                            onClicked: Notifications.clear()
                        }
                    }
                }

                Repeater {
                    // newest first, at most three cards on screen
                    model: Notifications.active.slice(0, 3)

                    Rectangle {
                        id: toast
                        required property var modelData
                        width: col.width
                        height: content.implicitHeight + Theme.ps(10)
                        radius: Theme.ps(6)
                        color: Qt.alpha(Theme.fg, ma.containsMouse ? 0.12 : 0.07)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.margins: Theme.ps(4)
                            width: Theme.ps(2)
                            radius: Theme.ps(1)
                            color: toast.modelData.urgency === 2 ? Theme.red
                                 : toast.modelData.urgency === 0 ? Qt.alpha(Theme.fg, 0.25)
                                 : Theme.accent
                        }

                        Column {
                            id: content
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Theme.ps(10)
                            anchors.rightMargin: Theme.ps(6)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.ps(2)

                            Row {
                                width: parent.width
                                spacing: Theme.ps(5)

                                Text {
                                    width: parent.width - meta.width - Theme.ps(5)
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: toast.modelData.summary
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(8)
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    id: meta
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: toast.modelData.app
                                    color: Qt.alpha(Theme.fg, 0.45)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(7)
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                width: parent.width
                                visible: toast.modelData.body !== ""
                                text: toast.modelData.body
                                color: Qt.alpha(Theme.fg, 0.75)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(7)
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            // dunst `int:value:N` progress, exposed through hints
                            Rectangle {
                                width: parent.width
                                height: Theme.ps(4)
                                radius: Theme.ps(2)
                                visible: toast.modelData.progress >= 0
                                color: Qt.alpha(Theme.fg, 0.18)

                                Rectangle {
                                    width: parent.width * toast.modelData.progress / 100
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.accent
                                }
                            }
                        }

                        MouseArea {
                            id: ma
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
}

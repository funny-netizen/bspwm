import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Toast stack: positioned at bottom-right, aligned with window area (not
// under the bar). Minimalist, no border, subtle background blending with
// desktop. Focusable: false keeps keyboard input reaching apps.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: toastRoot
        property var modelData
        screen: modelData

        anchors {
            bottom: true
            right: true
        }
        margins {
            bottom: Theme.ps(16)
            right: Theme.ps(16)
        }
        aboveWindows: true
        focusable: false
        exclusiveZone: 0
        color: "transparent"

        // primary screen only
        visible: Notifications.active.length > 0 && modelData === Quickshell.screens[0]

        // 2K 27" monitor: scale fonts for larger screen, but keep toast compact
        implicitWidth: Theme.ps(360)
        implicitHeight: Math.min(Theme.ps(48) + Notifications.active.length * Theme.ps(60), Theme.ps(400))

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
            // subtle background that blends with desktop, no border
            radius: Theme.ps(8)
            color: Qt.alpha(Theme.bg, 0.85)

            Column {
                id: col
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.ps(14)
                spacing: Theme.ps(10)

                // clear-all button (top-left, minimalist)
                Text {
                    id: clearBtn
                    text: "Clear"
                    color: Theme.fg
                    font.family: "Noto Sans"
                    font.pixelSize: Theme.ps(11)
                    font.bold: true
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Theme.ps(6)
                        hoverEnabled: true
                        onClicked: Notifications.clear()
                    }
                }

                Repeater {
                    model: Notifications.active.slice(0, 3)

                    Rectangle {
                        id: toast
                        required property var modelData
                        width: col.width
                        height: content.implicitHeight + Theme.ps(12)
                        radius: Theme.ps(6)
                        color: Qt.alpha(Theme.bg, 0.92)

                        // urgency stripe on left (no inner border)
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.margins: Theme.ps(4)
                            width: Theme.ps(4)
                            radius: Theme.ps(2)
                            color: toast.modelData.urgency === 2 ? Theme.red
                                 : toast.modelData.urgency === 0 ? Qt.alpha(Theme.accent, 0.2)
                                 : Qt.alpha(Theme.accent, 0.4)
                        }

                        Column {
                            id: content
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Theme.ps(12)
                            anchors.rightMargin: Theme.ps(10)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.ps(4)

                            // summary line (bold, larger)
                            Text {
                                width: parent.width
                                text: toast.modelData.summary
                                color: Theme.fg
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.ps(12)
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            // app name (smaller, lighter)
                            Text {
                                width: parent.width
                                visible: toast.modelData.app !== ""
                                text: toast.modelData.app
                                color: Qt.alpha(Theme.fg, 0.6)
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.ps(10)
                                elide: Text.ElideRight
                            }

                            // body (wrapped, muted)
                            Text {
                                width: parent.width
                                visible: toast.modelData.body !== ""
                                text: toast.modelData.body
                                color: Qt.alpha(Theme.fg, 0.65)
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.ps(11)
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            // progress bar (optional, minimal)
                            Rectangle {
                                width: parent.width
                                height: Theme.ps(3)
                                visible: toast.modelData.progress >= 0
                                color: Qt.alpha(Theme.fg, 0.12)

                                Rectangle {
                                    width: parent.width * toast.modelData.progress / 100
                                    height: parent.height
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

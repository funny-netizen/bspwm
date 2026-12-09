import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Toast stack: positioned at top-right, anchored to the active workspace
// edge. Minimalist, no border, subtle background blending with desktop.
// Focusable: false keeps keyboard input reaching apps.
// Animated sliding in from right, out to right on close.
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
            top: Theme.ps(16)
            right: Theme.ps(16)
        }
        aboveWindows: true
        focusable: false
        exclusiveZone: 0
        color: "transparent"

        // primary screen only
        visible: Notifications.active.length > 0 && modelData === Quickshell.screens[0]

        // 2K 27" monitor: wider card to accommodate sliding animation
        implicitWidth: Theme.ps(400)
        implicitHeight: Math.min(Theme.ps(52) + Notifications.active.length * Theme.ps(64), Theme.ps(450))

        // Sliding animation properties
        property bool opening: false
        property real slideOffset: 0
        property real slideTarget: 0

        function raiseToast() {
            if (!toastRoot.visible) return
            toastRoot.opening = true
            toastRoot.slideTarget = 0
            toastRoot.slideOffset = Theme.ps(20)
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
            radius: Theme.ps(10)
            color: Qt.alpha(Theme.bg, 0.85)

            // Sliding container
            Rectangle {
                id: slideContainer
                anchors.fill: parent
                anchors.leftMargin: toastRoot.slideOffset
                color: "transparent"
                property real slideOffset: 0
                Behavior on slideOffset { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }

            Column {
                id: col
                anchors.left: slideContainer.left
                anchors.right: slideContainer.right
                anchors.margins: Theme.ps(14)
                spacing: Theme.ps(10)

                // empty header - no clear button

                Repeater {
                    model: Notifications.active.slice(0, 3)

                    Rectangle {
                        id: toast
                        required property var modelData
                        width: col.width
                        height: content.implicitHeight + Theme.ps(14)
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

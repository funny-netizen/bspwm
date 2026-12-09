import QtQuick
import Quickshell
import ".."

// Recent notifications popup (super+grave, the Commands DND row, or a
// right click on the Bell): vertical list from Notifications.history —
// urgency stripes, hover-dismiss, clear-all. DND itself stays on the bell's
// left click. No dunstctl / subprocess needed.
Popout {
    id: root

    cardWidth: Theme.ps(360)
    cardHeight: Math.min(Theme.ps(56) + Notifications.history.length * Theme.ps(64), Theme.ps(420))
    cardBorderWidth: 0

    function age(ts) {
        const d = Math.max(0, Date.now() / 1000 - ts / 1000)
        if (d < 60) return "now"
        if (d < 3600) return Math.floor(d / 60) + "m"
        if (d < 86400) return Math.floor(d / 3600) + "h"
        return Math.floor(d / 86400) + "d"
    }

    // header: clear all only (minimalist)
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theme.ps(16)

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifications.history.length > 0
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
    }

    Flickable {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.ps(10)
        anchors.bottom: parent.bottom
        contentHeight: notifCol.implicitHeight
        clip: true

        Column {
            id: notifCol
            width: parent.width
            spacing: Theme.ps(8)

            Text {
                visible: Notifications.history.length === 0
                text: "nothing missed"
                color: Qt.alpha(Theme.fg, 0.35)
                font.family: "Noto Sans"
                font.pixelSize: Theme.ps(11)
                topPadding: Theme.ps(6)
            }

            Repeater {
                model: Notifications.history

                Rectangle {
                    id: ncard
                    required property var modelData
                    width: notifCol.width
                    height: content.implicitHeight + Theme.ps(14)
                    radius: Theme.ps(6)
                    color: Qt.alpha(Theme.bg, cardMa.containsMouse ? 0.94 : 0.88)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    // urgency stripe on left
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.ps(4)
                        width: Theme.ps(4)
                        radius: Theme.ps(2)
                        color: ncard.modelData.urgency === 2 ? Theme.red
                             : ncard.modelData.urgency === 0 ? Qt.alpha(Theme.accent, 0.2)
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

                        // summary line (bold)
                        Text {
                            width: parent.width
                            text: ncard.modelData.summary
                            color: Theme.fg
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.ps(12)
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        // app name + age (smaller, lighter)
                        Text {
                            width: parent.width
                            visible: ncard.modelData.app !== ""
                            text: ncard.modelData.app + " · " + root.age(ncard.modelData.ts)
                            color: Qt.alpha(Theme.fg, 0.55)
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.ps(10)
                        }

                        // body (wrapped, muted)
                        Text {
                            width: parent.width
                            visible: ncard.modelData.body !== ""
                            text: ncard.modelData.body
                            color: Qt.alpha(Theme.fg, 0.65)
                            font.family: "Noto Sans"
                            font.pixelSize: Theme.ps(11)
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        // dismiss icon on hover
                        Row {
                            anchors.right: parent.right
                            spacing: Theme.ps(4)
                            visible: cardMa.containsMouse

                            Text {
                                text: "󰅖"
                                color: Theme.fg
                                font.family: "Noto Sans"
                                font.pixelSize: Theme.ps(11)
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -Theme.ps(4)
                                    hoverEnabled: true
                                    onClicked: Notifications.dismiss(ncard.modelData.nid)
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: cardMa
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                }
            }
        }
    }
}

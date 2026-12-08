import QtQuick
import Quickshell
import ".."

// Recent notifications popup (super+grave, the Commands DND row, or a
// right click on the Bell): vertical list from Notifications.history —
// urgency stripes, hover-dismiss, clear-all. DND itself stays on the bell's
// left click. No dunstctl / subprocess needed.
Popout {
    id: root

    cardWidth: Theme.ps(226)
    cardHeight: Math.min(Theme.ps(43) + list.contentHeight, Theme.ps(286))

    function age(ts) {
        const d = Math.max(0, Date.now() / 1000 - ts / 1000)
        if (d < 60) return "now"
        if (d < 3600) return Math.floor(d / 60) + "m"
        if (d < 86400) return Math.floor(d / 3600) + "h"
        return Math.floor(d / 86400) + "d"
    }

    // header: title + clear all
    Item {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theme.ps(15)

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
            visible: Notifications.history.length > 0
            text: "clear all"
            color: clearMa.containsMouse ? Theme.fg : Qt.alpha(Theme.fg, 0.5)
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

    Flickable {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.ps(5)
        anchors.bottom: parent.bottom
        contentHeight: notifCol.implicitHeight
        clip: true

        Column {
            id: notifCol
            width: parent.width
            spacing: Theme.ps(4)

            Text {
                visible: Notifications.history.length === 0
                text: "nothing missed"
                color: Qt.alpha(Theme.fg, 0.35)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(7)
                topPadding: Theme.ps(4)
            }

            Repeater {
                model: Notifications.history

                Rectangle {
                    id: ncard
                    required property var modelData
                    width: notifCol.width
                    height: content.implicitHeight + Theme.ps(9)
                    radius: Theme.ps(5)
                    color: Qt.alpha(Theme.fg, cardMa.containsMouse ? 0.1 : 0.06)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.ps(4)
                        width: Theme.ps(2)
                        radius: Theme.ps(1)
                        color: ncard.modelData.urgency === 2 ? Theme.red
                             : ncard.modelData.urgency === 0 ? Qt.alpha(Theme.fg, 0.25)
                             : Theme.accent
                    }

                    Column {
                        id: content
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Theme.ps(10)
                        anchors.rightMargin: Theme.ps(6)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.ps(1)

                        Item {
                            width: parent.width
                            height: Theme.ps(9)

                            Text {
                                anchors.left: parent.left
                                anchors.right: meta.left
                                anchors.rightMargin: Theme.ps(4)
                                text: ncard.modelData.summary
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(7)
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Row {
                                id: meta
                                anchors.right: parent.right
                                spacing: Theme.ps(5)

                                Text {
                                    text: ncard.modelData.app + " · " + root.age(ncard.modelData.ts)
                                    color: Qt.alpha(Theme.fg, 0.4)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(7)
                                }
                                Text {
                                    visible: cardMa.containsMouse
                                    text: "󰅖"
                                    color: disMa.containsMouse ? Theme.red : Qt.alpha(Theme.fg, 0.5)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.ps(7)
                                    MouseArea {
                                        id: disMa
                                        anchors.fill: parent
                                        anchors.margins: -Theme.ps(3)
                                        hoverEnabled: true
                                        onClicked: Notifications.dismiss(ncard.modelData.nid)
                                    }
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            visible: ncard.modelData.body !== ""
                            text: ncard.modelData.body
                            color: Qt.alpha(Theme.fg, 0.65)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(7)
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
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

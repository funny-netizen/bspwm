import QtQuick
import Quickshell
import ".."

// Recent notifications popup (super+grave, Commands DND row, or a right
// click on the Bell): compact list from Notifications.history with hover
// dismiss and clear all. Chrome, click-outside and Escape come from the
// shared Popout. Styled to match the toast stack.
Popout {
    id: root

    cardWidth: Theme.ps(340)
    cardHeight: Math.min(Theme.ps(58) + Notifications.history.length * Theme.ps(62), Theme.ps(420))
    cardBorderWidth: 1
    cardBorderColor: Qt.alpha(Theme.accent, 0.18)

    function age(ts) {
        const d = Math.max(0, Date.now() / 1000 - ts / 1000)
        if (d < 60) return "now"
        if (d < 3600) return Math.floor(d / 60) + "m"
        if (d < 86400) return Math.floor(d / 3600) + "h"
        return Math.floor(d / 86400) + "d"
    }

    // subtle right-to-left slide for the contents on open
    Connections {
        target: Notifications
        function onHistoryVisibleChanged() {
            if (Notifications.historyVisible) Qt.callLater(slideIn.restart)
        }
    }

    Item {
        id: contents
        anchors.fill: parent
        transform: Translate { id: shift; x: 0 }

        Item {
            id: header
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Theme.ps(14)

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "RECENT"
                color: Qt.alpha(Theme.accent, 0.8)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(9)
                font.bold: true
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Notifications.history.length > 0
                text: "Clear"
                color: Qt.alpha(Theme.fg, 0.5)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(9)
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Theme.ps(5)
                    hoverEnabled: true
                    onClicked: Notifications.clear()
                }
            }
        }

        Rectangle {
            id: divider
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.topMargin: Theme.ps(6)
            height: 1
            color: Qt.alpha(Theme.accent, 0.12)
        }

        Flickable {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: divider.bottom
            anchors.topMargin: Theme.ps(6)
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
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(10)
                    topPadding: Theme.ps(6)
                }

                Repeater {
                    model: Notifications.history

                    Rectangle {
                        id: ncard
                        required property var modelData
                        width: notifCol.width
                        height: cardBody.implicitHeight + Theme.ps(12)
                        radius: Theme.ps(7)
                        color: cardMa.containsMouse ? Qt.alpha(Theme.fg, 0.10)
                                                    : Qt.alpha(Theme.fg, 0.045)
                        border.width: 1
                        border.color: Qt.alpha(Theme.accent, 0.10)

                        Behavior on color { ColorAnimation { duration: 140 } }

                        // urgency rail
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Theme.ps(2)
                            color: ncard.modelData.urgency === 2 ? Theme.alert
                                 : ncard.modelData.urgency === 0 ? Qt.alpha(Theme.secondary, 0.4)
                                 : Theme.accent
                        }

                        Column {
                            id: cardBody
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Theme.ps(12)
                            anchors.rightMargin: Theme.ps(20)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.ps(3)

                            Text {
                                width: parent.width
                                text: ncard.modelData.summary
                                color: Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(11)
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: ncard.modelData.app !== ""
                                text: ncard.modelData.app.toUpperCase() + " · " + root.age(ncard.modelData.ts)
                                color: Qt.alpha(Theme.fg, 0.45)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(9)
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: ncard.modelData.body !== ""
                                text: ncard.modelData.body
                                color: Qt.alpha(Theme.fg, 0.62)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(10)
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                width: parent.width
                                height: Theme.ps(2)
                                radius: height / 2
                                visible: ncard.modelData.progress >= 0
                                color: Qt.alpha(Theme.fg, 0.10)

                                Rectangle {
                                    width: parent.width * ncard.modelData.progress / 100
                                    height: parent.height
                                    radius: height / 2
                                    color: Theme.accent
                                }
                            }
                        }

                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }

                        Text {
                            z: 1
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Theme.ps(6)
                            visible: cardMa.containsMouse
                            text: "×"
                            color: Qt.alpha(Theme.fg, 0.55)
                            font.family: Theme.fontFamily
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
            }
        }
    }

    NumberAnimation {
        id: slideIn
        target: shift
        property: "x"
        from: Theme.ps(18)
        to: 0
        duration: 200
        easing.type: Easing.OutCubic
    }
}

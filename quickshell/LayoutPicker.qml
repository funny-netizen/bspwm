import QtQuick
import Quickshell
import Quickshell.Io

// Layout picker popup anchored under the layout button: nine layouts as
// mini-diagram tiles (click applies, panel stays open for experimenting).
// Desktop tweaks live in their own popup now — SliderPopup.qml — opened by
// the button at the bottom. Every pixel value goes through Theme.ps().
Popout {
    id: root

    property var tweaksPopup   // SliderPopup instance supplied by LayoutButton

    cardWidth: Theme.ps(266)
    cardHeight: col.implicitHeight + 2 * cardPadding

    function toggle(): void { root.visible = !root.visible }

    // scriptable open/close: qs -p ~/.config/bspwm/quickshell ipc call layout toggle
    IpcHandler {
        target: "layout"
        function toggle(): void { root.toggle() }
    }

    // --- inline components ---

    component SectionLabel: Text {
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.ps(13)
        font.bold: true
        topPadding: Theme.ps(5)
    }

    // --- panel --- (chrome comes from Popout)

    Item {
        anchors.fill: parent

        Column {
            id: col
            anchors.fill: parent
            spacing: Theme.ps(5)

            SectionLabel { text: "Layout" }

            Grid {
                id: layoutGrid
                width: parent.width
                columns: 3
                spacing: Theme.ps(3)

                Repeater {
                    model: Wm.layouts

                    Rectangle {
                        id: tile
                        required property string modelData
                        readonly property bool current: Wm.layout === modelData

                        width: (layoutGrid.width - 2 * layoutGrid.spacing) / 3
                        height: Theme.ps(56)
                        radius: Theme.ps(9)
                        color: current ? Theme.selbg
                             : tileMa.containsMouse ? Qt.alpha(Theme.fg, 0.12)
                             : Qt.alpha(Theme.fg, 0.04)

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.ps(4)

                            LayoutIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Theme.ps(34)
                                height: Theme.ps(22)
                                layout: tile.modelData
                                masterColor: tile.current ? Theme.selfg : Theme.cyan
                                paneColor: tile.current ? Qt.alpha(Theme.selfg, 0.55)
                                                        : Qt.alpha(Theme.fg, 0.38)
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData
                                color: tile.current ? Theme.selfg : Qt.alpha(Theme.fg, 0.8)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(11)
                                font.bold: tile.current
                            }
                        }

                        MouseArea {
                            id: tileMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Wm.setLayout(tile.modelData)
                        }
                    }
                }
            }

            // entry point for the separate desktop-tweaks slider popup
            Rectangle {
                id: tweaksBtn
                width: parent.width
                height: Theme.ps(32)
                radius: Theme.ps(9)
                color: tweaksMa.containsMouse ? Qt.alpha(Theme.fg, 0.12)
                     : Qt.alpha(Theme.fg, 0.05)

                Behavior on color { ColorAnimation { duration: 120 } }

                Row {
                    anchors.centerIn: parent
                    spacing: Theme.ps(8)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰘳"
                        color: Theme.cyan
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(15)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Desktop Tweaks"
                        color: Qt.alpha(Theme.fg, 0.9)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(12)
                    }
                }

                MouseArea {
                    id: tweaksMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.visible = false
                        if (root.tweaksPopup) root.tweaksPopup.toggle()
                    }
                }
            }
        }
    }
}

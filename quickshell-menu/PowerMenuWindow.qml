import QtQuick
import Quickshell
import ".."

// Power menu content: four actions in a row, each behind a confirmation.
// MenuWindow.qml explains the window choice.
MenuWindow {
    id: root

    readonly property real actionW: Theme.ps(118)
    readonly property real actionH: Theme.ps(112)
    readonly property real actionGap: Theme.ps(10)

    cardWidth: Math.round(4 * actionW + 3 * actionGap + 2 * cardPadding)
    cardHeight: Math.round(2 * cardPadding + 2 * Theme.ps(20) + actionH)

    // no lock button: no screen locker is installed on this system
    readonly property var items: [
        { id: "suspend",  icon: "\ue9a3", label: "Suspend",  color: Theme.secondary },
        { id: "logout",   icon: "\ue991", label: "Logout",   color: Theme.primary },
        { id: "reboot",   icon: "\ue9c4", label: "Reboot",   color: Theme.yellow },
        { id: "shutdown", icon: "\ue9c0", label: "Shutdown", color: Theme.red }
    ]

    property string pending: ""
    // keyboard selection: action index on the first page, Yes/No (0/1) on
    // the confirmation page
    property int selected: 0
    property int confirmChoice: 0

    onPendingChanged: confirmChoice = 0

    function move(dir) {
        if (pending === "")
            selected = (selected + dir + items.length) % items.length
        else
            confirmChoice = (confirmChoice + dir + 2) % 2
    }

    function activate() {
        if (pending === "")
            pending = items[selected].id
        else if (confirmChoice === 0)
            run(pending)
        else
            pending = ""
    }

    function run(action) {
        if (action === "logout") {
            Quickshell.execDetached(["bspc", "quit"])
        } else if (action === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"])
        } else if (action === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"])
        } else if (action === "suspend") {
            // mute before suspending, like the old rofi script
            Quickshell.execDetached(["sh", "-c",
                "command -v pamixer >/dev/null 2>&1 && pamixer -m; systemctl suspend"])
        }
        root.dismissed()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: {
            if (root.pending !== "")
                root.pending = ""
            else
                root.dismissed()
        }
        Keys.onLeftPressed: root.move(-1)
        Keys.onRightPressed: root.move(1)
        Keys.onReturnPressed: root.activate()
        Keys.onEnterPressed: root.activate()

        // action row
        Row {
            visible: root.pending === ""
            anchors.centerIn: parent
            spacing: root.actionGap

            Repeater {
                model: root.items

                delegate: Rectangle {
                    id: btn
                    required property var modelData
                    required property int index
                    readonly property bool active: root.pending === ""
                        && root.selected === index

                    width: root.actionW
                    height: root.actionH
                    radius: Theme.ps(18)
                    color: active ? Qt.alpha(Theme.accent, 0.18)
                                  : Qt.alpha(Theme.fg, 0.06)
                    border.width: 1
                    border.color: active ? Qt.alpha(Theme.accent, 0.6)
                                         : Qt.alpha(Theme.fg, 0.08)

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Item {
                        anchors.centerIn: parent
                        width: parent.width
                        height: iconText.height + Theme.ps(8) + labelText.implicitHeight

                        Text {
                            id: iconText
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: btn.modelData.icon
                            font.family: "feather"
                            font.pixelSize: Theme.ps(30)
                            color: btn.modelData.color
                        }

                        Text {
                            id: labelText
                            anchors {
                                top: iconText.bottom; topMargin: Theme.ps(8)
                                horizontalCenter: parent.horizontalCenter
                            }
                            text: btn.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(12)
                            color: Qt.alpha(Theme.fg, 0.9)
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: if (root.pending === "") root.selected = btn.index
                        onPositionChanged: if (containsMouse && root.pending === "")
                            root.selected = btn.index
                        onClicked: {
                            root.selected = btn.index
                            root.pending = btn.modelData.id
                        }
                    }
                }
            }
        }

        // confirmation
        Item {
            id: confirm
            visible: root.pending !== ""
            anchors.centerIn: parent
            width: Math.max(headRow.width, Math.max(subtitle.implicitWidth, confirmRow.width))
            height: headRow.height + Theme.ps(6) + subtitle.implicitHeight
                    + Theme.ps(16) + confirmRow.height

            Row {
                id: headRow
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.ps(10)

                Text {
                    id: iconText2
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        const it = root.items.find(i => i.id === root.pending)
                        return it ? it.icon : ""
                    }
                    font.family: "feather"
                    font.pixelSize: Theme.ps(24)
                    color: Theme.secondary
                }

                Text {
                    id: titleText
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Are you sure?"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(18)
                    font.bold: true
                    color: Theme.fg
                }
            }

            Text {
                id: subtitle
                anchors {
                    top: headRow.bottom; topMargin: Theme.ps(6)
                    horizontalCenter: parent.horizontalCenter
                }
                text: {
                    const it = root.items.find(i => i.id === root.pending)
                    return it ? it.label : ""
                }
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(12)
                color: Theme.secondary
            }

            Row {
                id: confirmRow
                anchors {
                    top: subtitle.bottom; topMargin: Theme.ps(16)
                    horizontalCenter: parent.horizontalCenter
                }
                spacing: Theme.ps(10)

                Rectangle {
                    width: Theme.ps(90)
                    height: Theme.ps(38)
                    radius: Theme.ps(10)
                    color: root.confirmChoice === 0 ? Theme.accent
                                                    : Qt.alpha(Theme.accent, 0.25)

                    Text {
                        anchors.centerIn: parent
                        text: "Yes"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(13)
                        font.bold: true
                        color: root.confirmChoice === 0 ? Theme.selfg : Theme.fg
                    }
                    MouseArea {
                        id: yesMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.confirmChoice = 0
                        onPositionChanged: if (containsMouse) root.confirmChoice = 0
                        onClicked: root.run(root.pending)
                    }
                }

                Rectangle {
                    width: Theme.ps(90)
                    height: Theme.ps(38)
                    radius: Theme.ps(10)
                    color: root.confirmChoice === 1 ? Qt.alpha(Theme.fg, 0.16)
                                                    : Qt.alpha(Theme.fg, 0.06)

                    Text {
                        anchors.centerIn: parent
                        text: "No"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(13)
                        color: Qt.alpha(Theme.fg, 0.9)
                    }
                    MouseArea {
                        id: noMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: root.confirmChoice = 1
                        onPositionChanged: if (containsMouse) root.confirmChoice = 1
                        onClicked: root.pending = ""
                    }
                }
            }
        }
    }
}

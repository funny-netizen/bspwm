import QtQuick
import Quickshell

// Network popup — the window opened by clicking the bar's connection icon.
// Views only: every command and piece of state lives in Backend.qml. Visuals
// follow the same minimal, slightly futuristic card style as the toasts.
ShellRoot {
    FloatingWindow {
        id: win

        title: "Network"
        implicitWidth: 430
        implicitHeight: 560
        color: "transparent"

        // a hidden window must end the process or scripts/network desyncs
        onVisibleChanged: {
            if (visible) enterAnim.restart()
            else Qt.quit()
        }

        Backend { id: net }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: 14
            color: Theme.bg
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.22)
            opacity: 0
            transform: Translate { id: slide; y: -10 }

            ParallelAnimation {
                id: enterAnim
                NumberAnimation { target: slide; property: "y"; from: -10; to: 0
                                  duration: 160; easing.type: Easing.OutCubic }
                NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                                  duration: 160 }
            }

            // faint outer ring, same trick as the notification cards
            Rectangle {
                z: -1
                anchors.fill: parent
                radius: parent.radius + 3
                color: "transparent"
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.08)
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 18
                contentWidth: width
                contentHeight: content.implicitHeight
                clip: true
                flickableDirection: Flickable.VerticalFlick
                focus: true

                // Escape cancels a password prompt first, then closes the app.
                Keys.onEscapePressed: {
                    if (net.pwFor !== "") net.pwFor = ""
                    else Qt.quit()
                }

                Column {
                    id: content
                    width: parent.width
                    spacing: 6

                    // ---- header -----------------------------------------
                    Item {
                        width: parent.width
                        height: 30

                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 16
                            radius: 2
                            color: Theme.accent
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Network"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 18
                            font.bold: true
                        }
                        ActionButton {
                            id: rescan
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 82
                            text: net.scanning ? "scanning…" : "rescan"
                            onClicked: net.refresh(true)
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Qt.alpha(Theme.fg, 0.08)
                    }

                    // ---- status -----------------------------------------
                    Item {
                        width: parent.width
                        height: visible ? 22 : 0
                        visible: net.status !== ""

                        Rectangle {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 5
                            height: 5
                            radius: 3
                            color: net.status.indexOf("fail") !== -1 ||
                                   net.status.indexOf("Error") !== -1
                                ? Theme.alert : Theme.accent
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: net.status
                            color: Theme.disabled
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }

                    // ---- interfaces -------------------------------------
                    SectionLabel { text: "INTERFACES" }

                    Repeater {
                        model: net.devices
                        RowItem {
                            required property var modelData
                            width: content.width
                            active: modelData.state === "connected"

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: devState.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: (modelData.type === "wifi" ? "󰖩  " : "󰈀  ")
                                    + modelData.dev
                                color: parent.active ? Theme.accent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }
                            Text {
                                id: devState
                                anchors.right: modelData.type === "wifi"
                                    ? wifiToggle.left : parent.right
                                anchors.rightMargin: modelData.type === "wifi" ? 10 : 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.state === "connected"
                                    ? modelData.conn : modelData.state
                                color: parent.active ? Theme.green : Theme.disabled
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            Toggle {
                                id: wifiToggle
                                visible: modelData.type === "wifi"
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                on: net.wifiOn
                                onClicked: net.run(["nmcli", "radio", "wifi",
                                    net.wifiOn ? "off" : "on"],
                                    net.wifiOn ? "wifi off" : "wifi on")
                            }
                        }
                    }

                    // ---- traffic ----------------------------------------
                    Rectangle {
                        visible: net.devices.length > 0
                        width: parent.width
                        height: visible ? 54 : 0
                        radius: 9
                        color: Qt.alpha(Theme.accent, 0.08)
                        border.width: 1
                        border.color: Qt.alpha(Theme.accent, 0.18)

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.top: parent.top
                            anchors.topMargin: 6
                            text: "TRAFFIC"
                            color: Qt.alpha(Theme.accent, 0.8)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            text: "↓ " + net.fmtRate(net.traffic.down)
                                + "     ↑ " + net.fmtRate(net.traffic.up)
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                            elide: Text.ElideRight
                        }
                    }

                    // ---- VPN --------------------------------------------
                    SectionLabel {
                        visible: net.vpns.length > 0
                        text: "VPN"
                    }
                    Repeater {
                        model: net.vpns
                        RowItem {
                            required property var modelData
                            width: content.width
                            active: modelData.active

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: vpnState.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰦝  " + modelData.name
                                color: parent.active ? Theme.accent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }
                            Text {
                                id: vpnState
                                anchors.right: modelData.external
                                    ? parent.right : vpnToggle.left
                                anchors.rightMargin: modelData.external ? 12 : 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.external
                                    ? (modelData.active ? "on · external" : "external")
                                    : (modelData.active ? "on" : "off")
                                color: parent.active ? Theme.green : Theme.disabled
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Toggle {
                                id: vpnToggle
                                visible: !modelData.external
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                on: modelData.active
                                onClicked: net.run(["nmcli", "c",
                                    modelData.active ? "down" : "up",
                                    "id", modelData.name],
                                    (modelData.active ? "disconnecting " : "connecting ")
                                    + modelData.name + "…")
                            }
                        }
                    }

                    // ---- Bluetooth --------------------------------------
                    Item {
                        visible: net.btPresent
                        width: parent.width
                        height: visible ? 26 : 0

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "BLUETOOTH"
                            color: Qt.alpha(Theme.accent, 0.75)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }
                        ActionButton {
                            id: pairBtn
                            visible: net.btOn
                            anchors.right: btToggle.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 74
                            text: net.btScanning ? "scanning…" : "pair new"
                            onClicked: net.btScan()
                        }
                        Toggle {
                            id: btToggle
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            on: net.btOn
                            onClicked: net.run(["bluetoothctl", "power",
                                net.btOn ? "off" : "on"],
                                net.btOn ? "bluetooth off" : "bluetooth on")
                        }
                    }
                    Repeater {
                        model: net.btPresent && net.btOn ? net.btDevices : []
                        RowItem {
                            required property var modelData
                            width: content.width
                            active: modelData.connected
                            onClicked: mouse => mouse.button === Qt.RightButton
                                ? net.btForget(modelData)
                                : net.btToggleDevice(modelData)

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: btState.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰂯  " + modelData.name
                                color: parent.active ? Theme.accent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }
                            Text {
                                id: btState
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: parent.active ? "connected" : "paired"
                                color: parent.active ? Theme.green : Theme.disabled
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }
                    Repeater {
                        model: net.btPresent && net.btOn ? net.btFound : []
                        RowItem {
                            required property var modelData
                            width: content.width
                            onClicked: net.btPairNew(modelData)

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: btTag.left
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰂱  " + modelData.name
                                color: Qt.alpha(Theme.fg, 0.7)
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                elide: Text.ElideRight
                            }
                            Text {
                                id: btTag
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: "pair"
                                color: Theme.disabled
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }

                    // ---- Wi-Fi ------------------------------------------
                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Qt.alpha(Theme.fg, 0.08)
                    }
                    SectionLabel { text: "WI-FI NETWORKS" }
                    Text {
                        visible: net.nets.length === 0
                        width: parent.width
                        text: net.scanning ? "scanning…"
                            : net.wifiOn ? "no networks found" : "wifi is off"
                        color: Theme.disabled
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        topPadding: 4
                    }
                    Repeater {
                        model: net.nets
                        Column {
                            required property var modelData
                            readonly property bool asking: net.pwFor === modelData.ssid
                            width: content.width
                            spacing: 0

                            RowItem {
                                width: parent.width
                                active: modelData.inUse
                                onClicked: net.connectTo(modelData)

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: netTag.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: net.sigGlyph(modelData.signal) + "  "
                                        + modelData.ssid + (modelData.inUse ? "  󰄬" : "")
                                    color: parent.active ? Theme.accent : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    font.bold: parent.active
                                    elide: Text.ElideRight
                                }
                                Text {
                                    id: netTag
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (net.savedWifi.indexOf(modelData.ssid) !== -1
                                            ? "saved  " : "")
                                        + (modelData.security !== ""
                                           && modelData.security !== "--" ? "󰌾" : "")
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                            }

                            // inline password for a new secured network
                            Item {
                                id: pwArea
                                readonly property bool asking: parent.asking
                                width: parent.width
                                height: asking ? 42 : 0
                                visible: asking

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 3
                                    radius: 8
                                    color: Qt.alpha(Theme.fg, 0.07)
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.accent, 0.2)

                                    TextInput {
                                        id: pwInput
                                        anchors.left: parent.left
                                        anchors.leftMargin: 10
                                        anchors.right: joinBtn.left
                                        anchors.rightMargin: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        echoMode: TextInput.Password
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        focus: pwArea.asking
                                        selectByMouse: true
                                        onAccepted: net.connectPw(modelData.ssid, text)

                                        Text {
                                            visible: pwInput.text === ""
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "password"
                                            color: Theme.disabled
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                        }
                                    }
                                    ActionButton {
                                        id: joinBtn
                                        anchors.right: parent.right
                                        anchors.rightMargin: 5
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 58
                                        text: "join"
                                        active: true
                                        onClicked: net.connectPw(modelData.ssid, pwInput.text)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "left click connect · right click forget"
                        color: Qt.alpha(Theme.fg, 0.3)
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        topPadding: 4
                    }
                }
            }
        }
    }
}

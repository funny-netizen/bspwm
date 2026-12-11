import QtQuick
import Quickshell

// Network popup — the window opened by clicking the bar's connection icon.
// Views only: every command and piece of state lives in Backend.qml.
// Chrome and behavior mirror the bar's shared Popout (Commands, Calendar,
// Weather): same slide/fade, same border, same click-outside dismissal.
// It stays a FloatingWindow like MenuWindow because the Wi-Fi password
// field needs bspwm to route keyboard focus to it.
ShellRoot {
    FloatingWindow {
        id: win

        property int cardWidth: 430
        property int cardHeight: 560
        // A transparent fullscreen catcher needs a compositor. Without one
        // the window degrades to card-only, exactly like Popout.
        readonly property bool catcher: Theme.composited

        title: "Network"
        visible: true
        color: catcher ? "transparent" : Theme.bg
        implicitWidth: catcher
            ? (Quickshell.screens.length ? Quickshell.screens[0].width : 1920)
            : cardWidth
        implicitHeight: catcher
            ? (Quickshell.screens.length ? Quickshell.screens[0].height : 1080)
            : cardHeight

        // a hidden window must end the process or scripts/network desyncs
        onVisibleChanged: {
            if (!visible) Qt.quit()
        }

        Backend { id: net }

        // Outside-click catcher, exactly like Popout: transparent, fullscreen,
        // and below the card so only clicks past the card reach it.
        Rectangle {
            anchors.fill: parent
            visible: win.catcher
            color: "transparent"
            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }
        }

        Rectangle {
            id: card
            // Right-aligned under the bar, like a Popout clamped to the edge.
            x: win.catcher ? win.width - width - 8 : 0
            y: win.catcher ? Theme.effectiveBarHeight + Theme.ps(8) : 0
            width: win.cardWidth
            height: win.cardHeight
            radius: Theme.ps(9)
            color: Theme.bg
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.4)
            transform: Translate { id: slide; y: 0 }

            ParallelAnimation {
                id: enterAnim
                NumberAnimation { target: slide; property: "y"; from: -10; to: 0
                                  duration: 160; easing.type: Easing.OutCubic }
                NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                                  duration: 160 }
            }
            // fresh process per open — same effect as Popout's restart-on-show
            Component.onCompleted: enterAnim.start()

            // swallow card clicks so they don't fall through to the catcher
            MouseArea { anchors.fill: parent }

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
                            text: net.scanning ? "scanning…"
                                : net.networkManager ? "rescan" : "refresh"
                            onClicked: net.refresh(net.networkManager)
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
                                anchors.right: modelData.type === "wifi" &&
                                    net.networkManager
                                    ? wifiToggle.left : parent.right
                                anchors.rightMargin: modelData.type === "wifi" &&
                                    net.networkManager ? 10 : 12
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
                                visible: net.networkManager && modelData.type === "wifi"
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                on: net.wifiOn
                                onClicked: {
                                    if (!net.networkManager) return
                                    net.run(["nmcli", "radio", "wifi",
                                        net.wifiOn ? "off" : "on"],
                                        net.wifiOn ? "wifi off" : "wifi on")
                                }
                            }
                        }
                    }

                    // ---- dhcpcd -----------------------------------------
                    Item {
                        width: parent.width
                        height: visible ? implicitHeight : 0
                        visible: net.dhcpcd

                        Column {
                            width: parent.width
                            spacing: 0

                            SectionLabel { text: "DHCPCD" }

                            RowItem {
                                width: parent.width
                                Text {
                                    id: dhcpBackendKey
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "backend"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Text {
                                    anchors.left: dhcpBackendKey.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "dhcpcd" + (net.dhcpIface !== ""
                                        ? " · " + net.dhcpIface : "")
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }
                            RowItem {
                                width: parent.width
                                Text {
                                    id: dhcpAddressKey
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "address"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Text {
                                    anchors.left: dhcpAddressKey.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: net.dhcpIpv4 || net.dhcpIpv6 || "—"
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }
                            RowItem {
                                width: parent.width
                                Text {
                                    id: dhcpRouteKey
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "gateway"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Text {
                                    anchors.left: dhcpRouteKey.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: net.dhcpGateway || "—"
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }
                            RowItem {
                                width: parent.width
                                Text {
                                    id: dhcpStateKey
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "state"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Text {
                                    anchors.left: dhcpStateKey.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (net.dhcpType || "—") + " · " +
                                        (net.dhcpState || "—") +
                                        (net.dhcpLease ? " · " + net.dhcpLease : "")
                                    color: net.dhcpIpv4 || net.dhcpIpv6
                                        ? Theme.green : Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                            }
                            RowItem {
                                width: parent.width
                                Text {
                                    id: dhcpDnsKey
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "dns"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Text {
                                    anchors.left: dhcpDnsKey.right
                                    anchors.leftMargin: 10
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: net.dhcpDns || "—"
                                    color: Theme.disabled
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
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
                        visible: net.networkManager && net.vpns.length > 0
                        height: visible ? implicitHeight : 0
                        text: "VPN"
                    }
                    Repeater {
                        model: net.networkManager ? net.vpns : []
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
                                anchors.right: modelData.external ||
                                    !net.networkManager
                                    ? parent.right : vpnToggle.left
                                anchors.rightMargin: modelData.external ||
                                    !net.networkManager ? 12 : 10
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
                                visible: net.networkManager && !modelData.external
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                on: modelData.active
                                onClicked: {
                                    if (!net.networkManager) return
                                    net.run(["nmcli", "c",
                                        modelData.active ? "down" : "up",
                                        "id", modelData.name],
                                        (modelData.active ? "disconnecting " : "connecting ")
                                        + modelData.name + "…")
                                }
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
                        visible: net.networkManager
                        width: parent.width
                        height: net.networkManager ? 1 : 0
                        color: Qt.alpha(Theme.fg, 0.08)
                    }
                    SectionLabel {
                        visible: net.networkManager
                        height: visible ? implicitHeight : 0
                        text: "WI-FI NETWORKS"
                    }
                    Text {
                        visible: net.networkManager && net.nets.length === 0
                        height: visible ? implicitHeight : 0
                        width: parent.width
                        text: net.scanning ? "scanning…"
                            : net.wifiOn ? "no networks found" : "wifi is off"
                        color: Theme.disabled
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        topPadding: 4
                    }
                    Repeater {
                        model: net.networkManager ? net.nets : []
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
                        visible: net.networkManager
                        height: visible ? implicitHeight : 0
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

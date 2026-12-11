import QtQuick
import Quickshell

// Active connection indicator (icon-only; connection details live in
// the network app). Click toggles the quickshell network app; right
// click opens the deep settings for the backend that is actually active —
// nm-connection-editor for NetworkManager, a hint for dhcpcd.
BarModule {
    id: root

    icon: Sys.netIcon
    iconColor: Sys.vpnOn ? Theme.green : Sys.online ? Theme.cyan : Theme.red

    onClicked: mouse => {
        if (mouse.button === Qt.RightButton) {
            if (Sys.networkBackend === "networkmanager") {
                Quickshell.execDetached(["nm-connection-editor"])
            } else if (Sys.networkBackend === "dhcpcd") {
                Quickshell.execDetached(["notify-send", "-t", "4000",
                    "Network", "Dhcpcd backend: edit /etc/dhcpcd.conf, then restart dhcpcd.service"])
            } else {
                Quickshell.execDetached(["notify-send", "-t", "4000",
                    "Network", "No active NetworkManager or dhcpcd backend"])
            }
        } else
            Quickshell.execDetached([Theme.configDir + "/scripts/network"])
    }
}

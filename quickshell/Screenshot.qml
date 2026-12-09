import QtQuick
import Quickshell

// Flameshot launcher.
BarModule {
    icon: "󰻛"
    iconColor: Theme.magenta
    onClicked: Quickshell.execDetached(["flameshot", "gui"])
}

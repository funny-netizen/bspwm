import QtQuick

// Opens the Quickshell power menu (unused by Bar.qml; kept for other ports).
BarModule {
    icon: "⏻"
    iconColor: Theme.red
    onClicked: Wm.openPowerMenu()
}

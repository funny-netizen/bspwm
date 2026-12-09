//@ pragma UseQApplication
import Quickshell
import "help"
import "menu"
import "notifications"

ShellRoot {
    // instantiate the singletons so their IpcHandlers / D-Bus notification
    // server register even before any bar button or hotkey is used
    property var colorPicker: ColorPicker
    property var notifications: Notifications
    property var weatherSettings: WeatherSettings
    property var help: Help

    // centered popups, instantiated once (the bar itself repeats per screen)
    AppLauncher {}
    PowerMenu {}

    // toast stack — top-right, separate from the bar
    NotificationToast {}

    Variants {
        model: Quickshell.screens
        Bar {}
    }
}

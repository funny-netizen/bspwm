//@ pragma UseQApplication
import Quickshell

ShellRoot {
    // instantiate the singletons so their IpcHandlers / D-Bus notification
    // server register even before any bar button or hotkey is used
    property var colorPicker: ColorPicker
    property var notifications: Notifications

    // toast stack — top-right, separate from the bar
    NotificationToast {}

    Variants {
        model: Quickshell.screens
        Bar {}
    }
}

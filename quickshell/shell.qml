//@ pragma UseQApplication
import Quickshell

ShellRoot {
    // instantiate the color picker singleton so its IpcHandler registers
    // even before the bar button is clicked
    property var colorPicker: ColorPicker

    Variants {
        model: Quickshell.screens
        Bar {}
    }
}

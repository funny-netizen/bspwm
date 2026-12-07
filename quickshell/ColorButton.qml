import QtQuick

// Bar button for the manual color picker (also on super + shift + c).
// Sits next to the layout button. The icon uses the same global scale
// knob as every other bar element (Theme.barScale / element-scale slider).
BarModule {
    id: root

    iconColor: Theme.primary

    // nf-fa-palette glyph; bigger than the default 15px icon, still
    // driven by the same global scale knob as other bar elements
    extraContent: Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf53f"
        color: root.iconColor
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: Math.round(20 * Theme.barScale)
        Behavior on color { ColorAnimation { duration: 250 } }
    }

    onClicked: {
        palettePicker.visible = false
        ColorPicker.open(root)
    }

    // Drop-down palette list, anchored here in the bar like LayoutPicker's
    // picker. ColorPicker's in-popup button toggles this same instance.
    PalettePicker {
        id: palettePicker
        anchorItem: root
    }

    Component.onCompleted: ColorPicker.palettePicker = palettePicker
}

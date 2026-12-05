import QtQuick

// Current layout as a live mini-diagram. Scroll cycles layouts; left-click
// opens the layout picker, right-click opens the separate desktop-tweaks
// slider popup. Both popups share Theme.ps() sizing.
BarModule {
    id: root

    // lets Bar.qml's right-click-on-empty-bar toggle the layout popup
    property alias pickerVisible: picker.visible
    property alias tweaksVisible: tweaks.visible

    onClicked: m => {
        if (m.button === Qt.RightButton) {
            picker.visible = false
            tweaks.visible = !tweaks.visible
        } else {
            tweaks.visible = false
            picker.visible = !picker.visible
        }
    }
    onScrolled: dir => Wm.cycleLayout(dir)

    LayoutIcon {
        anchors.verticalCenter: parent.verticalCenter
        layout: Wm.layout
    }

    LayoutPicker {
        id: picker
        anchorItem: root
        tweaksPopup: tweaks
    }

    SliderPopup {
        id: tweaks
        anchorItem: root
    }
}

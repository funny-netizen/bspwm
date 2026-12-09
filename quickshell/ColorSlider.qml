import QtQuick

// Minimal slider — Quickshell ships no QtQuick.Controls. Track, handle and
// mouse area all share one width so the handle follows the cursor exactly.
// Every dimension goes through Theme.ps() like the rest of the popups.
Item {
    id: slider

    property real from: 0
    property real to: 1
    property real value: 0
    property string displayText: ""
    // Amount changed per mouse-wheel notch (for example 3° hue or 2% S/L).
    property real wheelStep: 0.02

    // value label sits to the right; it is not part of the draggable track
    readonly property real labelSpace: Theme.ps(52)
    readonly property real trackWidth: Math.max(Theme.ps(20), width - labelSpace)
    readonly property real ratio: (value - from) / (to - from)

    signal changed(real v)
    signal dragStarted()
    signal dragEnded()

    property bool dragging: false

    width: parent.width
    height: Theme.ps(20)

    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: slider.trackWidth
        height: Theme.ps(5)
        radius: Theme.ps(2)
        color: Qt.alpha(Theme.fg, 0.25)
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(slider.trackWidth - width,
                               slider.ratio * slider.trackWidth - width / 2))
        width: Theme.ps(14)
        height: Theme.ps(14)
        radius: width / 2
        color: Theme.accent
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: slider.displayText
        font.pixelSize: Theme.ps(10)
        font.family: Theme.fontFamily
        color: Qt.alpha(Theme.fg, 0.75)
    }

    MouseArea {
        id: sliderMa
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: slider.trackWidth
        preventStealing: true
        hoverEnabled: true

        function setValue(v) {
            const next = Math.max(slider.from, Math.min(slider.to, v))
            if (next !== slider.value)
                slider.changed(next)
            // Do not assign slider.value here: the parent owns that binding.
            // Its update keeps reset clicks and slider input in sync.
        }

        function apply(x) {
            const t = Math.max(0, Math.min(1, x / slider.trackWidth))
            setValue(slider.from + t * (slider.to - slider.from))
        }

        onPressed: {
            if (!slider.dragging) {
                slider.dragging = true
                slider.dragStarted()
            }
            apply(mouseX)
        }
        onPositionChanged: if (sliderMa.pressed) apply(mouseX)
        onWheel: wheel => {
            const delta = wheel.angleDelta.y !== 0
                ? wheel.angleDelta.y / 120 : wheel.pixelDelta.y / 40
            if (delta !== 0)
                setValue(slider.value + delta * slider.wheelStep)
            wheel.accepted = true
        }
        onReleased: {
            if (slider.dragging) {
                slider.dragging = false
                slider.dragEnded()
            }
        }
        onCanceled: {
            if (slider.dragging) {
                slider.dragging = false
                slider.dragEnded()
            }
        }
    }
}

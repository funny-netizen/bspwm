import QtQuick
import Quickshell.Io
import "palettes.js" as Palettes

// Drop-down palette picker anchored under the bar's Color button, using the
// same Popout chrome and downward slide as LayoutPicker. The Select Palettes
// button in ColorPicker switches to this popup and hides the color controls.
Popout {
    id: root

    readonly property real headerHeight: Theme.ps(28)
    readonly property real rowHeight: Theme.ps(26)
    readonly property real rowSpacing: Theme.ps(3)
    readonly property real rowPadding: Theme.ps(8)
    readonly property int presetCount: Palettes.presets.length
    readonly property real swatchStripWidth: 8 * Theme.ps(3) + 7 * Theme.ps(4)
    // Row content needs padding on both sides: swatches, gap, label, right pad.
    readonly property real rowContentWidth: 3 * rowPadding + swatchStripWidth
                                          + paletteMetrics.advanceWidth
    readonly property real headerContentWidth: Theme.ps(68) + rowSpacing
                                             + headerMetrics.advanceWidth
    readonly property real contentWidth: Math.max(rowContentWidth, headerContentWidth)
                                       + Theme.ps(8)
    // Assign Popout's properties instead of redeclaring them: a redeclared
    // cardWidth/cardHeight shadows the base property and Popout's internal
    // bindings keep using its 300x300 default.
    cardWidth: contentWidth + 2 * cardPadding
    // Fixed, explicit height. Column.implicitHeight is evaluated before the
    // Repeater delegates exist, which clipped the last rows out of the card.
    cardHeight: headerHeight
              + presetCount * rowHeight
              + presetCount * rowSpacing
              + 2 * cardPadding

    function toggle(): void { root.visible = !root.visible }
    function open(): void { root.visible = true }
    function returnToColorPicker(): void {
        root.visible = false
        Qt.callLater(function() { ColorPicker.open(root.anchorItem) })
    }

    IpcHandler {
        target: "palettes"
        function toggle(): void { root.toggle() }
    }

    Item {
        anchors.fill: parent

        TextMetrics {
            id: headerMetrics
            font.family: Theme.fontFamily
            font.pixelSize: Theme.ps(12)
            text: "Select Palettes"
        }

        TextMetrics {
            id: paletteMetrics
            font.family: Theme.fontFamily
            font.pixelSize: Theme.ps(11)
            text: Palettes.presets.reduce(function(longest, preset) {
                return preset.name.length > longest.length ? preset.name : longest
            }, "")
        }

        Column {
            id: col
            anchors.fill: parent
            spacing: root.rowSpacing

            Row {
                width: parent.width
                height: root.headerHeight
                spacing: root.rowSpacing

                Rectangle {
                    width: Theme.ps(68)
                    height: parent.height
                    radius: Theme.ps(6)
                    color: backMa.containsMouse ? Qt.alpha(Theme.fg, 0.14)
                                                : Qt.alpha(Theme.fg, 0.06)

                    Text {
                        anchors.fill: parent
                        text: "← Back"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(11)
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    MouseArea {
                        id: backMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.returnToColorPicker()
                    }
                }

                Text {
                    width: parent.width - Theme.ps(68) - parent.spacing
                    height: parent.height
                    text: "Select Palettes"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(12)
                    font.bold: true
                    verticalAlignment: Text.AlignVCenter
                }
            }

            Repeater {
                model: Palettes.presets

                Rectangle {
                    id: row
                    property var preset: modelData
                    property bool selected: ColorPicker.selectedPresetId === preset.id

                    width: parent.width
                    height: root.rowHeight
                    radius: Theme.ps(6)
                    color: row.selected ? Qt.alpha(Theme.accent, 0.24)
                         : paletteMa.containsMouse ? Qt.alpha(Theme.fg, 0.13)
                         : Qt.alpha(Theme.fg, 0.05)
                    border.width: row.selected ? 1 : 0
                    border.color: Theme.accent

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: root.rowPadding
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.rowPadding

                        Row {
                            spacing: Theme.ps(4)

                            Repeater {
                                model: 8
                                Rectangle {
                                    width: Theme.ps(3)
                                    height: Theme.ps(10)
                                    radius: 1
                                    color: row.preset.semantic[index]
                                }
                            }
                        }

                        Text {
                            text: row.preset.name
                            color: row.selected ? Theme.fg : Qt.alpha(Theme.fg, 0.9)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(11)
                        }
                    }

                    MouseArea {
                        id: paletteMa
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: ColorPicker.applyPresetById(row.preset.id)
                    }
                }
            }
        }
    }
}

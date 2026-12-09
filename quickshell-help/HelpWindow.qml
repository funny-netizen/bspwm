import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import ".."

// Keybind cheatsheet parsed live from sxhkdrc — same data source as the old
// rofi script, no rofi dependency. Managed FloatingWindow so the filter field
// gets keyboard focus; bspwmrc pins the "QuickshellMenu" title floating, above
// and borderless.
FloatingWindow {
    id: root

    signal dismissed()

    readonly property bool catcher: Sys.composited

    // height stays as-is; width follows a 16:9 card
    readonly property int cardHeight: Theme.ps(440)
    readonly property int cardWidth: Math.round(cardHeight * 16 / 9)

    property string query: ""
    property var entries: []
    property var filtered: []

    function parse(src) {
        const out = []
        let last = ""
        for (const raw of src.split(/\r?\n/)) {
            const line = raw.replace(/\s+$/, "")
            const m = /^#\s*===\s*(.+?)\s*===$/.exec(line)
            if (m) {
                out.push({ section: m[1].trim() })
                last = ""
                continue
            }
            if (/^#/.test(line)) {
                last = line.replace(/^#\s*/, "").trim()
                continue
            }
            // keybind line (starts with a letter or XF86/Print token)
            if (/^[A-Za-z]/.test(line) && last) {
                out.push({ key: line.trim(), desc: last })
                last = ""
                continue
            }
            last = ""
        }
        return out
    }

    function rebuild() {
        const q = root.query.trim().toLowerCase()
        if (!q) { root.filtered = root.entries; return }
        root.filtered = root.entries.filter(e => e.section
            ? e.section.toLowerCase().includes(q)
            : (e.key + " " + e.desc).toLowerCase().includes(q))
    }

    FileView {
        path: Theme.configDir + "/sxhkd/sxhkdrc"
        onLoaded: {
            root.entries = root.parse(text())
            root.rebuild()
        }
        onLoadFailed: {
            root.entries = []
            root.filtered = []
        }
    }

    onQueryChanged: rebuild()

    title: "QuickshellMenu"
    color: catcher ? "transparent" : Theme.bg
    implicitWidth: catcher ? (Quickshell.screens.length ? Quickshell.screens[0].width : 1920) : root.cardWidth
    implicitHeight: catcher ? (Quickshell.screens.length ? Quickshell.screens[0].height : 1080) : root.cardHeight
    visible: true

    Rectangle {
        anchors.fill: parent
        visible: root.catcher
        color: Qt.rgba(0, 0, 0, 0.45)
        MouseArea { anchors.fill: parent; onClicked: root.dismissed() }
    }

    Rectangle {
        id: card
        width: root.cardWidth
        height: root.cardHeight
        x: Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        radius: Theme.ps(9)
        color: Theme.bg
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.4)

        transform: Translate { id: slide; x: 0 }
        ParallelAnimation {
            id: enterAnim
            NumberAnimation { target: slide; property: "x"; from: 24; to: 0
                              duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "opacity"; from: 0; to: 1
                              duration: 180 }
        }
        Component.onCompleted: enterAnim.start()

        MouseArea { anchors.fill: parent }

        Column {
            anchors.fill: parent
            anchors.margins: Theme.ps(12)
            spacing: Theme.ps(8)

            Item {
                width: parent.width
                height: Theme.ps(20)
                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰌌  Keybindings"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(12)
                    font.bold: true
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "×"
                    color: Qt.alpha(Theme.fg, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(15)
                    MouseArea { anchors.fill: parent; onClicked: root.dismissed() }
                }
            }

            Rectangle {
                width: parent.width
                height: Theme.ps(32)
                color: Theme.altbg
                radius: Theme.ps(5)
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.35)

                Text {
                    anchors.fill: parent
                    anchors.margins: Theme.ps(7)
                    verticalAlignment: Text.AlignVCenter
                    text: "filter keybindings…"
                    color: Qt.alpha(Theme.fg, 0.3)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(11)
                    visible: !filterField.text
                }

                TextInput {
                    id: filterField
                    anchors.fill: parent
                    anchors.margins: Theme.ps(7)
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.ps(11)
                    selectByMouse: true
                    focus: true
                    onTextChanged: root.query = text
                    Keys.onEscapePressed: {
                        if (text) text = ""
                        else root.dismissed()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(Theme.fg, 0.12)
            }

            ListView {
                id: lv
                width: parent.width
                height: parent.height - filterField.height - Theme.ps(72)
                clip: true
                model: root.filtered
                spacing: Theme.ps(1)
                rightMargin: Theme.ps(10)
                ScrollBar.vertical: sb

                delegate: Item {
                    required property var modelData
                    width: lv.width
                    height: modelData.section ? Theme.ps(26) : Theme.ps(22)

                    Text {
                        visible: !!modelData.section
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "── " + modelData.section + " ──"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(10)
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    Row {
                        visible: !modelData.section
                        anchors.fill: parent
                        spacing: Theme.ps(8)

                        Text {
                            width: Theme.ps(190)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.key ?? ""
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(10)
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.desc ?? ""
                            color: Qt.alpha(Theme.fg, 0.55)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ps(10)
                            elide: Text.ElideRight
                        }
                    }
                }
            }

        }

        ScrollBar {
            id: sb
            anchors.top: card.top
            anchors.right: card.right
            anchors.bottom: card.bottom
            anchors.rightMargin: Theme.ps(4)
            width: Theme.ps(8)
            policy: ScrollBar.AlwaysOn
            LayoutMirroring.enabled: false
            background: Rectangle {
                color: Qt.alpha(Theme.fg, 0.06)
                radius: width / 2
            }
            contentItem: Rectangle {
                color: Qt.alpha(Theme.accent, 0.6)
                radius: width / 2
            }
        }

        Keys.onEscapePressed: root.dismissed()
    }
}

import QtQuick
import Quickshell
import ".."

// App launcher content: a 7-column icon grid over a search field, replacing
// `rofi -show drun`. Opened by super+d, the bar's Launcher button, or
// `qs ipc call applauncher toggle`. MenuWindow.qml explains the window
// choice and the fresh-map-per-open trick.
MenuWindow {
    id: root

    // ---- geometry (popup-scale aware like every other popup) ----
    readonly property int cols: 7
    readonly property real gap: Theme.ps(8)
    readonly property real baseCellH: Theme.ps(84)
    readonly property real searchH: Theme.ps(30)
    readonly property real screenW: Quickshell.screens.length ? Quickshell.screens[0].width : 1920
    readonly property real screenH: Quickshell.screens.length ? Quickshell.screens[0].height : 1080
    readonly property real maxW: screenW - Theme.ps(80)
    readonly property real maxH: screenH - Theme.ps(80)
    readonly property real cellW: Math.min(Theme.ps(128),
        (maxW - 2 * cardPadding - (cols - 1) * gap) / cols)
    cardWidth: Math.round(cols * cellW + (cols - 1) * gap + 2 * cardPadding)
    // 16:9 aspect ratio, width fixed, height auto-clamped to screen
    cardHeight: Math.min(Math.round(cardWidth * 9 / 16), maxH)
    // rows and cellH computed from cardHeight
    readonly property real gridArea: cardHeight - 2 * cardPadding - searchH - gap
    readonly property int rows: Math.max(1, Math.floor((gridArea + gap) / (baseCellH + gap)))
    readonly property real cellH: Math.floor((gridArea - (rows - 1) * gap) / rows)

    // ---- data ----
    property string query: ""
    property var filtered: []
    readonly property var allApps: DesktopEntries.applications.values

    onAllAppsChanged: rebuild()
    onQueryChanged: rebuild()
    Component.onCompleted: rebuild()

    function matches(e, q) {
        if ((e.name || "").toLowerCase().includes(q)) return true
        if ((e.genericName || "").toLowerCase().includes(q)) return true
        if ((e.comment || "").toLowerCase().includes(q)) return true
        if ((e.id || "").toLowerCase().includes(q)) return true
        for (const k of (e.keywords || []))
            if (String(k).toLowerCase().includes(q)) return true
        return false
    }

    function rebuild() {
        const q = query.trim().toLowerCase()
        const seen = new Set()
        const arr = []
        for (const e of (allApps || [])) {
            if (!e || e.noDisplay || !e.name || seen.has(e.id))
                continue
            if (!e.command || e.command.length === 0)
                continue
            seen.add(e.id)
            if (q && !matches(e, q))
                continue
            arr.push(e)
        }
        arr.sort((a, b) => {
            const an = a.name.toLowerCase(), bn = b.name.toLowerCase()
            if (q) {
                const ap = an.startsWith(q) ? 0 : an.includes(q) ? 1 : 2
                const bp = bn.startsWith(q) ? 0 : bn.includes(q) ? 1 : 2
                if (ap !== bp) return ap - bp
            }
            return an.localeCompare(bn)
        })
        filtered = arr
        Qt.callLater(() => {
            grid.currentIndex = arr.length ? 0 : -1
            grid.positionViewAtBeginning()
        })
    }

    function iconSource(e) {
        return Quickshell.iconPath(String(e.icon ?? ""), "application-x-executable")
    }

    function launch(e) {
        if (!e) return
        // execute() ignores runInTerminal and field codes (documented),
        // so terminal apps are rebuilt around kitty here
        if (e.runInTerminal)
            Quickshell.execDetached({
                command: ["kitty", "-e"].concat(e.command || []),
                workingDirectory: e.workingDirectory || ""
            })
        else
            e.execute()
        root.dismissed()
    }

    function moveSelection(dx, dy) {
        const n = filtered.length
        if (n === 0) return
        let i = grid.currentIndex < 0 ? 0 : grid.currentIndex
        if (dx !== 0) {
            const row = Math.floor(i / cols)
            const maxCol = Math.min(cols, n - row * cols) - 1
            const col = (i % cols) + dx
            if (col < 0) i = Math.max(0, i - 1)
            else if (col > maxCol) i = Math.min(n - 1, i + 1)
            else i = row * cols + col
        } else if (dy !== 0) {
            let j = i + dy * cols
            if (j < 0) j = i
            if (j >= n) {
                const lastRow = Math.floor((n - 1) / cols)
                const target = lastRow * cols + (i % cols)
                j = target < n ? target : n - 1
            }
            i = j
        }
        grid.currentIndex = i
        grid.positionViewAtIndex(i, GridView.Contain)
    }

    Item {
        anchors.fill: parent

        Rectangle {
            id: searchBar
            anchors { top: parent.top; left: parent.left; right: parent.right }
            height: root.searchH
            radius: Theme.ps(9)
            color: Theme.altbg
            border.width: search.activeFocus ? Math.max(1, Theme.ps(1)) : 0
            border.color: Qt.alpha(Theme.accent, 0.7)

            Text {
                id: searchIcon
                anchors {
                    left: parent.left; leftMargin: Theme.ps(14)
                    verticalCenter: parent.verticalCenter
                }
                text: "󰍉"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(15)
                color: Theme.accent
            }

            Text {
                anchors {
                    left: searchIcon.right; leftMargin: Theme.ps(10)
                    right: counter.left; rightMargin: Theme.ps(10)
                    verticalCenter: parent.verticalCenter
                }
                visible: search.text.length === 0
                text: "Search"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(14)
                color: Qt.alpha(Theme.fg, 0.45)
            }

            TextInput {
                id: search
                anchors {
                    left: searchIcon.right; leftMargin: Theme.ps(10)
                    right: counter.left; rightMargin: Theme.ps(10)
                    verticalCenter: parent.verticalCenter
                }
                color: Theme.fg
                selectionColor: Theme.accent
                selectedTextColor: Theme.selfg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(14)
                clip: true
                focus: true
                onTextChanged: root.query = text

                Component.onCompleted: forceActiveFocus()

                Keys.onEscapePressed: {
                    if (text.length > 0) {
                        text = ""
                        root.query = ""
                    } else {
                        root.dismissed()
                    }
                }
                Keys.onUpPressed: root.moveSelection(0, -1)
                Keys.onDownPressed: root.moveSelection(0, 1)
                Keys.onLeftPressed: event => {
                    if (text.length === 0) {
                        root.moveSelection(-1, 0)
                        event.accepted = true
                    }
                }
                Keys.onRightPressed: event => {
                    if (text.length === 0) {
                        root.moveSelection(1, 0)
                        event.accepted = true
                    }
                }
                Keys.onReturnPressed: root.launch(root.filtered[grid.currentIndex])
                Keys.onEnterPressed: root.launch(root.filtered[grid.currentIndex])
            }

            Text {
                id: counter
                anchors {
                    right: parent.right; rightMargin: Theme.ps(16)
                    verticalCenter: parent.verticalCenter
                }
                text: root.filtered.length + " apps"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.ps(11)
                color: Qt.alpha(Theme.fg, 0.45)
            }
        }

        GridView {
            id: grid
            anchors {
                top: searchBar.bottom; topMargin: root.gap
                left: parent.left; right: parent.right; bottom: parent.bottom
            }
            cellWidth: root.cellW
            cellHeight: root.cellH
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.filtered
            currentIndex: -1
            onModelChanged: currentIndex = count > 0 ? 0 : -1

            delegate: Rectangle {
                id: cell
                required property var modelData
                required property int index

                width: grid.cellWidth
                height: grid.cellHeight
                color: index === grid.currentIndex ? Qt.alpha(Theme.accent, 0.18)
                     : hover.containsMouse ? Qt.alpha(Theme.fg, 0.10)
                     : "transparent"
                radius: Theme.ps(10)
                border.width: index === grid.currentIndex ? Math.max(1, Theme.ps(1)) : 0
                border.color: Qt.alpha(Theme.accent, 0.75)

                Item {
                    anchors.centerIn: parent
                    width: cell.width - Theme.ps(12)
                    height: iconBox.height + Theme.ps(6) + nameText.implicitHeight

                    Item {
                        id: iconBox
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Theme.ps(50)
                        height: Theme.ps(50)

                        Image {
                            id: appIcon
                            anchors.fill: parent
                            source: root.iconSource(cell.modelData)
                            sourceSize.width: Math.round(Theme.ps(50) * 2)
                            sourceSize.height: Math.round(Theme.ps(50) * 2)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: appIcon.status !== Image.Ready
                            radius: Theme.ps(10)
                            color: Qt.alpha(Theme.accent, 0.18)

                            Text {
                                anchors.centerIn: parent
                                text: String(cell.modelData.name || "?").charAt(0).toUpperCase()
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.ps(22)
                                font.bold: true
                                color: Theme.accent
                            }
                        }
                    }

                    Text {
                        id: nameText
                        anchors {
                            top: iconBox.bottom; topMargin: Theme.ps(6)
                            left: parent.left; right: parent.right
                        }
                        text: cell.modelData.name
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.ps(11)
                        color: index === grid.currentIndex ? Theme.fg : Qt.alpha(Theme.fg, 0.85)
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.launch(cell.modelData)
                    onEntered: grid.currentIndex = cell.index
                }
            }
        }
    }
}

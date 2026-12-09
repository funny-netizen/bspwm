import QtQuick
import Quickshell

// Time only. Left-click slides the date into view inline (pill widens to
// reveal it, click again to close). Right-click opens the calendar.
BarModule {
    id: root

    property bool dateVisible: false

    // Mirror this module's internal Row so the appended dateReveal item
    // lands before the time label instead of after — makes it slide
    // out to the left instead of the right.
    LayoutMirroring.enabled: true
    LayoutMirroring.childrenInherit: true

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    label: Qt.formatDateTime(clock.date, "h:mm AP")

    onClicked: m => {
        if (m.button === Qt.LeftButton)
            root.dateVisible = !root.dateVisible
        else
            calendar.visible = !calendar.visible
    }

    CalendarPopup {
        id: calendar
        anchorItem: root
        // don't let the mirroring above leak into the popup's own layout
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: false
    }

    // sliding date reveal, appended into BarModule's row via extraContent
    Item {
        id: dateReveal
        clip: true
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: root.dateVisible ? dateText.implicitWidth : 0
        implicitHeight: dateText.implicitHeight
        Behavior on implicitWidth {
            NumberAnimation { duration: 300; easing.type: Easing.InOutCubic }
        }

        Text {
            id: dateText
            text: Qt.formatDateTime(clock.date, "ddd MMM d")
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            opacity: root.dateVisible ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }
        }
    }
}

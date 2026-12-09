import QtQuick

// Small muted-accent section heading used between groups of rows.
Text {
    color: Qt.alpha(Theme.accent, 0.75)
    font.family: Theme.fontFamily
    font.pixelSize: 12
    font.bold: true
    topPadding: 6
    leftPadding: 12
    rightPadding: 12
}

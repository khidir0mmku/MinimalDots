import QtQuick
import ".."

Text {
    id: root
    property bool vertical: false
    property bool showDay: false
    property bool interactive: true
    property date now: new Date()

    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: vertical ? (Theme.fontSize - 2) : Theme.fontSize
    font.bold: true
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: vertical
        ? Qt.formatDateTime(now, showDay ? "ddd" : "dd")
        : Qt.formatDateTime(now, showDay ? "dddd" : "dd MMM")

    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showDay = !root.showDay
    }
}

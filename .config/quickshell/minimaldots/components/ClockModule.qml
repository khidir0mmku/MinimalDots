import QtQuick
import ".."

Text {
    id: root
    property bool vertical: false
    property date now: new Date()

    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: vertical ? (Theme.fontSize - 1) : Theme.fontSize
    font.bold: true
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    lineHeight: vertical ? 1.0 : 1.0
    text: Qt.formatDateTime(now, vertical ? "HH\nmm" : "HH:mm")
}

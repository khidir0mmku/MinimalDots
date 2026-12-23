import QtQuick
import "../../.."

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: 50
    implicitHeight: 22
    radius: 6
    color: root.checked ? Theme.primary : Theme.surface

    Text {
        anchors.centerIn: parent
        text: root.checked ? "ON" : "OFF"
        color: root.checked ? Theme.bg : Theme.muted
        font.family: Theme.font
        font.pixelSize: 10
        font.bold: root.checked
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

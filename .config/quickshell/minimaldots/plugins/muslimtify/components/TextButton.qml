import QtQuick
import "../../.."

Rectangle {
    id: root
    property string text: ""
    signal clicked()

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 24
    radius: 6
    color: mouse.containsMouse
        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
        : Theme.surface

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Math.max(10, Theme.fontSize - 1)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

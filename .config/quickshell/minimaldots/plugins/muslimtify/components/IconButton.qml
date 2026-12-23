import QtQuick
import "../../.."

Rectangle {
    id: root
    property string icon: ""
    property color iconColor: Theme.fg
    property bool filled: false
    signal clicked()

    implicitWidth: 26
    implicitHeight: 26
    radius: 6
    color: root.filled
        ? Theme.primary
        : (mouse.containsMouse ? Theme.surface : "transparent")

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.filled ? Theme.bg : root.iconColor
        font.family: Theme.font
        font.pixelSize: 12
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

import QtQuick
import "../../.."

Rectangle {
    id: root
    property real value: 0

    implicitHeight: 4
    radius: height / 2
    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
    clip: true

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * Math.max(0, Math.min(1, root.value))
        radius: parent.radius
        color: Theme.primary

        Behavior on width {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }
    }
}

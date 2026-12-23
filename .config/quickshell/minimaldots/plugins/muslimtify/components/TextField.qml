import QtQuick
import "../../.."

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder: ""
    property bool invalid: false
    readonly property bool editing: input.activeFocus
    signal editingFinished()

    implicitHeight: 28
    radius: 6
    color: Theme.surface
    border.width: 1
    border.color: root.invalid
        ? Theme.danger
        : (input.activeFocus ? Theme.primary : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12))

    Text {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        verticalAlignment: Text.AlignVCenter
        visible: input.text === "" && !input.activeFocus
        text: root.placeholder
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: Math.max(10, Theme.fontSize - 1)
        elide: Text.ElideRight
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        verticalAlignment: Text.AlignVCenter
        color: Theme.fg
        selectionColor: Theme.primary
        selectedTextColor: Theme.bg
        font.family: Theme.font
        font.pixelSize: Math.max(10, Theme.fontSize - 1)
        clip: true
        onAccepted: {
            input.focus = false
            root.editingFinished()
        }
        onActiveFocusChanged: {
            if (!activeFocus) root.editingFinished()
        }
    }
}

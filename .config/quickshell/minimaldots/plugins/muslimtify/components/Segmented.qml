import QtQuick
import "../../.."

Row {
    id: root
    property var options: []
    property string value: ""
    signal changed(string value)

    spacing: 6

    Repeater {
        model: root.options

        Rectangle {
            required property var modelData
            readonly property string optValue: typeof modelData === "string" ? modelData : String(modelData.value)
            readonly property string optLabel: typeof modelData === "string" ? modelData : String(modelData.label)
            readonly property bool selected: optValue === root.value

            implicitWidth: optText.implicitWidth + 20
            implicitHeight: 26
            radius: 6
            color: selected ? Theme.primary : Theme.surface

            Text {
                id: optText
                anchors.centerIn: parent
                text: optLabel
                color: selected ? Theme.bg : Theme.fg
                font.family: Theme.font
                font.pixelSize: Math.max(10, Theme.fontSize - 1)
                font.bold: selected
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.changed(optValue)
            }
        }
    }
}

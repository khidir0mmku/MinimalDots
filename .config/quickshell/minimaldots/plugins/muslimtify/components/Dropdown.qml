import QtQuick
import "../../.."

Column {
    id: root
    property string label: ""
    property string value: ""
    property var options: []
    property bool searchable: false
    signal changed(string value)

    property bool open: false
    property string searchQuery: ""

    readonly property var normalizedOptions: {
        const list = root.options || []
        const out = []
        for (let i = 0; i < list.length; i++) {
            const item = list[i]
            if (typeof item === "string") {
                out.push({ value: item, label: item })
            } else if (item && typeof item === "object") {
                out.push({ value: String(item.value), label: String(item.label || item.value) })
            }
        }
        return out
    }

    readonly property var filteredOptions: {
        const q = root.searchQuery.trim().toLowerCase()
        if (!root.searchable || q === "") return root.normalizedOptions
        return root.normalizedOptions.filter(function(item) {
            return item.label.toLowerCase().indexOf(q) !== -1 || item.value.toLowerCase().indexOf(q) !== -1
        })
    }

    readonly property string selectedLabel: {
        for (let i = 0; i < root.normalizedOptions.length; i++) {
            if (root.normalizedOptions[i].value === root.value)
                return root.normalizedOptions[i].label
        }
        return root.value
    }

    spacing: 4

    StyledText {
        visible: root.label !== ""
        text: root.label
        font.pixelSize: Math.max(10, Theme.fontSize - 2)
        color: Theme.muted
    }

    Rectangle {
        width: parent.width
        height: 28
        radius: 6
        color: Theme.surface
        border.width: 1
        border.color: root.open ? Theme.primary : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)

        Text {
            anchors.left: parent.left
            anchors.right: arrow.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            text: root.selectedLabel
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Math.max(10, Theme.fontSize - 1)
            elide: Text.ElideRight
        }

        Text {
            id: arrow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 8
            text: root.open ? "▴" : "▾"
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 11
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.open = !root.open
                if (!root.open) root.searchQuery = ""
            }
        }
    }

    Rectangle {
        visible: root.open
        width: parent.width
        height: Math.min(dropdownCol.implicitHeight + 8, 176)
        radius: 6
        color: Theme.surface
        border.width: 1
        border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.16)
        clip: true

        Column {
            id: dropdownCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 4
            spacing: 4

            TextField {
                visible: root.searchable
                width: parent.width
                placeholder: "Search..."
                onTextChanged: root.searchQuery = text
            }

            ListView {
                width: parent.width
                height: Math.min(contentHeight, 130)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.filteredOptions

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isSelected: modelData.value === root.value

                    width: ListView.view.width
                    height: 24
                    radius: 4
                    color: itemMouse.containsMouse
                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                        : (isSelected ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) : "transparent")

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        verticalAlignment: Text.AlignVCenter
                        text: modelData.label
                        color: isSelected ? Theme.primary : Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Math.max(10, Theme.fontSize - 1)
                        font.bold: isSelected
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.changed(modelData.value)
                            root.open = false
                            root.searchQuery = ""
                        }
                    }
                }
            }
        }
    }
}

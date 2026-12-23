import QtQuick
import "../.."
import "lib/Model.js" as Model

// MinimalDots bar widget for Muslimtify.
// Left click toggles the panel. Right click switches between prayer time and countdown.
Item {
    id: root

    required property var service
    property bool vertical: false
    property bool panelOpen: false
    property bool showRemaining: false
    signal toggleRequested()

    readonly property var next: root.service ? root.service.next : null
    readonly property bool soon: !!root.next && root.next.remaining <= Model.SOON_MINUTES
    readonly property string label: root.next ? Model.barLabel(root.next, root.showRemaining) : Model.ICONS.mosque
    readonly property string compactLabel: root.next ? (root.showRemaining ? ("-" + Math.max(0, Math.round(root.next.remaining)) + "m") : root.next.time) : ""

    visible: root.service !== null && !root.service.missing && (!!root.next || root.service.available)
    implicitWidth: root.vertical ? Math.max(28, Theme.barThickness - 6) : Math.ceil(pillRow.implicitWidth + 14)
    implicitHeight: root.vertical ? Math.ceil(pillCol.implicitHeight + 10) : Math.max(18, Theme.barThickness - 6)

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: root.panelOpen
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
            : (root.soon
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
                : (mouse.containsMouse ? Theme.surface : "transparent"))
        border.width: (root.panelOpen || root.soon) ? 1 : 0
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.4)

        // Horizontal bar mode
        Row {
            id: pillRow
            visible: !root.vertical
            anchors.centerIn: parent
            spacing: 5

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Model.ICONS.mosque
                color: (root.panelOpen || root.soon) ? Theme.primary : Theme.fg
                font.family: Theme.font
                font.pixelSize: 12
            }

            Text {
                visible: !!root.next
                anchors.verticalCenter: parent.verticalCenter
                text: root.label
                color: (root.panelOpen || root.soon) ? Theme.primary : Theme.fg
                font.family: Theme.font
                font.pixelSize: Math.max(10, Theme.fontSize - 1)
                font.bold: root.soon || root.panelOpen
            }
        }

        // Vertical bar mode
        Column {
            id: pillCol
            visible: root.vertical
            anchors.centerIn: parent
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Model.ICONS.mosque
                color: (root.panelOpen || root.soon) ? Theme.primary : Theme.fg
                font.family: Theme.font
                font.pixelSize: 12
            }

            Text {
                visible: !!root.next && root.compactLabel !== ""
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.compactLabel
                color: (root.panelOpen || root.soon) ? Theme.primary : Theme.fg
                font.family: Theme.font
                font.pixelSize: 9
                font.bold: root.soon || root.panelOpen
                horizontalAlignment: Text.AlignHCenter
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: event => {
                if (event.button === Qt.RightButton) {
                    root.showRemaining = !root.showRemaining
                } else {
                    root.toggleRequested()
                }
            }
        }
    }
}

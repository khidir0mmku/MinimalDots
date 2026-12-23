import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import ".."

GridLayout {
    id: root
    property bool vertical: false

    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    columnSpacing: vertical ? 0 : 4
    rowSpacing: vertical ? 4 : 0

    // Hanya tampilkan workspace yang ada di Hyprland (terisi / aktif), urut berdasarkan ID
    Repeater {
        model: {
            let list = Hyprland.workspaces.values.filter(ws => ws.id > 0);
            list.sort((a, b) => a.id - b.id);
            return list;
        }

        delegate: Rectangle {
            id: pill
            required property var modelData
            property bool isActive: Hyprland.focusedMonitor?.activeWorkspace?.id === modelData.id
            property bool isHovered: mouseArea.containsMouse

            Layout.alignment: Qt.AlignCenter

            // Menjaga ukuran pas di mode horizontal maupun vertikal
            implicitWidth: root.vertical
                ? Math.max(24, wsLabel.implicitWidth + 8)
                : Math.max(isActive ? 26 : 18, wsLabel.implicitWidth + (isActive ? 14 : 10))
            implicitHeight: root.vertical
                ? (isActive ? 26 : 20)
                : 20
            radius: 6
            color: isActive ? Theme.primary : (isHovered ? Theme.surface : "transparent")

            Behavior on implicitWidth { NumberAnimation { duration: 150 } }
            Behavior on implicitHeight { NumberAnimation { duration: 150 } }
            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: wsLabel
                anchors.centerIn: parent
                text: String(pill.modelData.id)
                color: pill.isActive ? Theme.bg : (pill.isHovered ? Theme.fg : Theme.muted)
                font.family: Theme.font
                font.pixelSize: 11
                font.bold: pill.isActive
            }

            MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + pill.modelData.id + " })")
            }
        }
    }
}

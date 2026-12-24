import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root
    property bool vertical: false
    // Max allowed width (horizontal) or height (vertical). Negative means unbounded.
    property real maxExtent: -1

    readonly property int activeWorkspaceId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? -1
    readonly property var workspaceList: {
        let list = Hyprland.workspaces.values.filter(ws => ws.id > 0);
        list.sort((a, b) => a.id - b.id);
        return list;
    }

    readonly property real contentExtent: root.vertical ? wsLayout.implicitHeight : wsLayout.implicitWidth
    readonly property real clampedExtent: root.maxExtent >= 0
        ? Math.max(0, Math.min(contentExtent, root.maxExtent))
        : contentExtent
    readonly property bool overflowing: root.maxExtent >= 0 && contentExtent > root.maxExtent + 0.5
    readonly property bool canScrollPrev: overflowing && (root.vertical ? wsFlick.contentY > 1 : wsFlick.contentX > 1)
    readonly property bool canScrollNext: overflowing && (root.vertical
        ? wsFlick.contentY < Math.max(0, wsFlick.contentHeight - wsFlick.height) - 1
        : wsFlick.contentX < Math.max(0, wsFlick.contentWidth - wsFlick.width) - 1)

    implicitWidth: root.vertical ? wsLayout.implicitWidth : clampedExtent
    implicitHeight: root.vertical ? clampedExtent : wsLayout.implicitHeight
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight
    clip: true

    function clampScroll(value) {
        const maxScroll = root.vertical
            ? Math.max(0, wsFlick.contentHeight - wsFlick.height)
            : Math.max(0, wsFlick.contentWidth - wsFlick.width);
        return Math.max(0, Math.min(maxScroll, value));
    }

    function ensureActiveVisible() {
        if (!overflowing || activeWorkspaceId < 0) {
            if (root.vertical) wsFlick.contentY = 0;
            else wsFlick.contentX = 0;
            return;
        }
        for (let i = 0; i < wsRepeater.count; i++) {
            const item = wsRepeater.itemAt(i);
            if (!item || item.modelData.id !== activeWorkspaceId) continue;
            if (root.vertical) {
                const top = item.y;
                const bottom = item.y + item.height;
                if (top < wsFlick.contentY) {
                    wsFlick.contentY = clampScroll(top - 4);
                } else if (bottom > wsFlick.contentY + wsFlick.height) {
                    wsFlick.contentY = clampScroll(bottom - wsFlick.height + 4);
                }
            } else {
                const left = item.x;
                const right = item.x + item.width;
                if (left < wsFlick.contentX) {
                    wsFlick.contentX = clampScroll(left - 4);
                } else if (right > wsFlick.contentX + wsFlick.width) {
                    wsFlick.contentX = clampScroll(right - wsFlick.width + 4);
                }
            }
            break;
        }
    }

    onActiveWorkspaceIdChanged: Qt.callLater(ensureActiveVisible)
    onClampedExtentChanged: Qt.callLater(ensureActiveVisible)
    onContentExtentChanged: {
        if (root.vertical) wsFlick.contentY = clampScroll(wsFlick.contentY);
        else wsFlick.contentX = clampScroll(wsFlick.contentX);
        Qt.callLater(ensureActiveVisible);
    }

    Flickable {
        id: wsFlick
        anchors.fill: parent
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: root.vertical ? Flickable.VerticalFlick : Flickable.HorizontalFlick
        contentWidth: root.vertical ? width : wsLayout.implicitWidth
        contentHeight: root.vertical ? wsLayout.implicitHeight : height

        Behavior on contentX { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on contentY { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        GridLayout {
            id: wsLayout
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            columnSpacing: root.vertical ? 0 : 4
            rowSpacing: root.vertical ? 4 : 0
            width: root.vertical ? wsFlick.width : implicitWidth
            height: root.vertical ? implicitHeight : wsFlick.height

            // Hanya tampilkan workspace yang ada di Hyprland (terisi / aktif), urut berdasarkan ID
            Repeater {
                id: wsRepeater
                model: root.workspaceList

                delegate: Rectangle {
                    id: pill
                    required property var modelData
                    property bool isActive: root.activeWorkspaceId === modelData.id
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
    }

    // Scroll with mouse wheel or touchpad when workspaces overflow
    WheelHandler {
        enabled: root.overflowing
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = root.vertical
                ? (event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x)
                : (event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y);
            const step = delta === 0 ? 0 : (delta > 0 ? -32 : 32);
            if (root.vertical) {
                wsFlick.contentY = root.clampScroll(wsFlick.contentY + step);
            } else {
                wsFlick.contentX = root.clampScroll(wsFlick.contentX + step);
            }
            event.accepted = true;
        }
    }

    // Subtle scroll indicator at clipped edges (clickable to nudge scroll)
    Rectangle {
        visible: root.canScrollPrev
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: root.vertical ? parent.right : undefined
        anchors.bottom: root.vertical ? undefined : parent.bottom
        height: root.vertical ? 10 : parent.height
        width: root.vertical ? parent.width : 10
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.78)
        radius: 3

        Text {
            anchors.centerIn: parent
            text: root.vertical ? "▴" : "‹"
            color: Theme.primary
            font.family: Theme.font
            font.pixelSize: 10
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.vertical) wsFlick.contentY = root.clampScroll(wsFlick.contentY - 56);
                else wsFlick.contentX = root.clampScroll(wsFlick.contentX - 56);
            }
        }
    }

    Rectangle {
        visible: root.canScrollNext
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.left: root.vertical ? parent.left : undefined
        anchors.top: root.vertical ? undefined : parent.top
        height: root.vertical ? 10 : parent.height
        width: root.vertical ? parent.width : 10
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.78)
        radius: 3

        Text {
            anchors.centerIn: parent
            text: root.vertical ? "▾" : "›"
            color: Theme.primary
            font.family: Theme.font
            font.pixelSize: 10
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.vertical) wsFlick.contentY = root.clampScroll(wsFlick.contentY + 56);
                else wsFlick.contentX = root.clampScroll(wsFlick.contentX + 56);
            }
        }
    }
}

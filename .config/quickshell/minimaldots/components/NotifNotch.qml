import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root

    required property var controller
    property string edge: "top" // "top" | "bottom" | "left" | "right"
    property color fillColor: Theme.barBgColor
    property int filletSize: Theme.hugRadius
    property int maxDropHeight: 28
    property int maxSideWidth: 280
    property int sideHeight: 54

    readonly property bool isBottom: edge === "bottom"
    readonly property bool isLeft: edge === "left"
    readonly property bool isRight: edge === "right"
    readonly property bool isVerticalEdge: isLeft || isRight

    // Single animation progress (0 = closed, 1 = fully open)
    property real progress: controller.active ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: controller.active ? 260 : 210
            easing.type: controller.active ? Easing.OutCubic : Easing.InCubic
        }
    }

    readonly property bool shown: progress > 0.001
    readonly property real currentHeight: maxDropHeight * progress
    readonly property real currentFilletH: Math.min(filletSize, currentHeight)
    readonly property real targetSideWidth: Math.min(
        maxSideWidth,
        Math.max(180, Math.max(sideTitleMetrics.advanceWidth, sideBodyMetrics.advanceWidth) + 42)
    )
    readonly property real currentSideWidth: targetSideWidth * progress
    readonly property real currentFilletV: Math.min(filletSize, currentSideWidth)
    readonly property real bodyWidthH: Math.max(180, Math.min(420, notifBodyMetrics.advanceWidth + 36))

    visible: shown
    width: isVerticalEdge ? currentSideWidth : (bodyWidthH + (filletSize * 2))
    height: isVerticalEdge ? (sideHeight + (filletSize * 2)) : currentHeight

    onEdgeChanged: {
        leftFillet.requestPaint();
        rightFillet.requestPaint();
        topFillet.requestPaint();
        bottomFillet.requestPaint();
    }

    // ==================== HORIZONTAL MODE (TOP / BOTTOM) ====================

    // Left concave fillet
    Canvas {
        id: leftFillet
        visible: !root.isVerticalEdge && width > 0.5 && height > 0.5
        x: notchBody.x - width
        y: root.isBottom ? (root.height - height) : 0
        width: root.filletSize
        height: root.currentFilletH

        property color c: root.fillColor
        property bool flipped: root.isBottom
        onCChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()

        onPaint: {
            if (width <= 0 || height <= 0) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a);
            ctx.beginPath();
            if (flipped) {
                ctx.moveTo(width, height);
                ctx.lineTo(0, height);
                ctx.quadraticCurveTo(width, height, width, 0);
            } else {
                ctx.moveTo(width, 0);
                ctx.lineTo(0, 0);
                ctx.quadraticCurveTo(width, 0, width, height);
            }
            ctx.closePath();
            ctx.fill();
        }
    }

    // Center horizontal notch body
    Rectangle {
        id: notchBody
        visible: !root.isVerticalEdge
        x: (root.width - width) / 2
        y: root.isBottom ? (root.height - height) : 0
        width: root.bodyWidthH
        height: root.currentHeight
        clip: true
        color: root.fillColor
        topLeftRadius: root.isBottom ? root.filletSize * Math.min(1, root.progress * 1.4) : 0
        topRightRadius: root.isBottom ? root.filletSize * Math.min(1, root.progress * 1.4) : 0
        bottomLeftRadius: root.isBottom ? 0 : root.filletSize * Math.min(1, root.progress * 1.4)
        bottomRightRadius: root.isBottom ? 0 : root.filletSize * Math.min(1, root.progress * 1.4)

        TextMetrics {
            id: notifBodyMetrics
            font.family: Theme.font
            font.pixelSize: 11
            text: notifBodyText.text
        }

        Text {
            id: notifBodyText
            anchors.centerIn: parent
            anchors.verticalCenterOffset: (root.isBottom ? 1 : -1) * (1 - root.progress) * 4
            width: Math.max(0, parent.width - 28)
            opacity: Math.max(0, (root.progress - 0.25) / 0.75)
            text: root.controller.body !== ""
                ? root.controller.body
                : (root.controller.appName !== "" ? root.controller.appName : root.controller.summary)
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 11
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.dismiss()
        }
    }

    // Right concave fillet
    Canvas {
        id: rightFillet
        visible: !root.isVerticalEdge && width > 0.5 && height > 0.5
        x: notchBody.x + notchBody.width
        y: root.isBottom ? (root.height - height) : 0
        width: root.filletSize
        height: root.currentFilletH

        property color c: root.fillColor
        property bool flipped: root.isBottom
        onCChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()

        onPaint: {
            if (width <= 0 || height <= 0) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a);
            ctx.beginPath();
            if (flipped) {
                ctx.moveTo(0, height);
                ctx.lineTo(width, height);
                ctx.quadraticCurveTo(0, height, 0, 0);
            } else {
                ctx.moveTo(0, 0);
                ctx.lineTo(width, 0);
                ctx.quadraticCurveTo(0, 0, 0, height);
            }
            ctx.closePath();
            ctx.fill();
        }
    }

    // ==================== VERTICAL MODE (LEFT / RIGHT) ====================

    TextMetrics {
        id: sideTitleMetrics
        font.family: Theme.font
        font.pixelSize: 11
        font.bold: true
        text: root.controller.summary
    }

    TextMetrics {
        id: sideBodyMetrics
        font.family: Theme.font
        font.pixelSize: 10
        text: root.controller.body !== "" ? root.controller.body : root.controller.appName
    }

    // Top concave fillet (joins smoothly with vertical bar)
    Canvas {
        id: topFillet
        visible: root.isVerticalEdge && width > 0.5 && height > 0.5
        x: root.isRight ? (root.width - width) : 0
        y: sideNotch.y - height
        width: root.currentFilletV
        height: root.filletSize

        property color c: root.fillColor
        property bool flipped: root.isRight
        onCChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()

        onPaint: {
            if (width <= 0 || height <= 0) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a);
            ctx.beginPath();
            if (flipped) {
                ctx.moveTo(width, height);
                ctx.lineTo(width, 0);
                ctx.quadraticCurveTo(width, height, 0, height);
            } else {
                ctx.moveTo(0, height);
                ctx.lineTo(0, 0);
                ctx.quadraticCurveTo(0, height, width, height);
            }
            ctx.closePath();
            ctx.fill();
        }
    }

    // Side notch body
    Rectangle {
        id: sideNotch
        visible: root.isVerticalEdge
        x: root.isRight ? (root.width - width) : 0
        y: root.filletSize
        width: root.currentSideWidth
        height: root.sideHeight
        clip: true
        color: root.fillColor
        topLeftRadius: root.isRight ? root.filletSize * Math.min(1, root.progress * 1.4) : 0
        bottomLeftRadius: root.isRight ? root.filletSize * Math.min(1, root.progress * 1.4) : 0
        topRightRadius: root.isLeft ? root.filletSize * Math.min(1, root.progress * 1.4) : 0
        bottomRightRadius: root.isLeft ? root.filletSize * Math.min(1, root.progress * 1.4) : 0

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            spacing: 2
            opacity: Math.max(0, (root.progress - 0.25) / 0.75)

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    implicitWidth: 6
                    implicitHeight: 6
                    radius: 3
                    color: root.controller.urgency === 2 ? "#ff6b6b" : Theme.primary
                }

                Text {
                    text: root.controller.summary
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            Text {
                visible: root.controller.body !== "" || root.controller.appName !== ""
                text: root.controller.body !== "" ? root.controller.body : root.controller.appName
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.dismiss()
        }
    }

    // Bottom concave fillet (joins smoothly with vertical bar)
    Canvas {
        id: bottomFillet
        visible: root.isVerticalEdge && width > 0.5 && height > 0.5
        x: root.isRight ? (root.width - width) : 0
        y: sideNotch.y + sideNotch.height
        width: root.currentFilletV
        height: root.filletSize

        property color c: root.fillColor
        property bool flipped: root.isRight
        onCChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()

        onPaint: {
            if (width <= 0 || height <= 0) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, c.a);
            ctx.beginPath();
            if (flipped) {
                ctx.moveTo(width, 0);
                ctx.lineTo(width, height);
                ctx.quadraticCurveTo(width, 0, 0, 0);
            } else {
                ctx.moveTo(0, 0);
                ctx.lineTo(0, height);
                ctx.quadraticCurveTo(0, 0, width, 0);
            }
            ctx.closePath();
            ctx.fill();
        }
    }
}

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

    // Progress animasi tunggal (0 = tertutup, 1 = terbuka penuh) agar buka/tutup mulus
    property real progress: controller.active ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: controller.active ? 260 : 210
            easing.type: controller.active ? Easing.OutCubic : Easing.InCubic
        }
    }

    readonly property bool shown: progress > 0.001
    readonly property real currentHeight: maxDropHeight * progress
    readonly property real currentFillet: Math.min(filletSize, currentHeight)
    readonly property real currentSideWidth: Math.min(maxSideWidth, Math.max(180, sideMetrics.advanceWidth + 40)) * progress

    visible: shown
    width: isVerticalEdge ? currentSideWidth : (notchBody.width + (filletSize * 2))
    height: isVerticalEdge ? sideHeight : currentHeight

    // ==================== MODE HORIZONTAL (ATAS / BAWAH) ====================

    // Lekukan cekung KIRI (menyatu mulus dengan bar)
    Canvas {
        id: leftFillet
        visible: !root.isVerticalEdge && height > 0.5
        anchors.right: notchBody.left
        anchors.top: root.isBottom ? undefined : parent.top
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        width: root.filletSize
        height: root.currentFillet

        property color c: root.fillColor
        property bool flipped: root.isBottom
        onCChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()

        onPaint: {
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

    // Badan notch tengah (tanpa border supaya benar-benar satu kesatuan dengan bar)
    Rectangle {
        id: notchBody
        visible: !root.isVerticalEdge
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: root.isBottom ? undefined : parent.top
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        width: Math.max(180, Math.min(420, notifBodyMetrics.advanceWidth + 36))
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
            width: parent.width - 28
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

    // Lekukan cekung KANAN (menyatu mulus dengan bar)
    Canvas {
        id: rightFillet
        visible: !root.isVerticalEdge && height > 0.5
        anchors.left: notchBody.right
        anchors.top: root.isBottom ? undefined : parent.top
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        width: root.filletSize
        height: root.currentFillet

        property color c: root.fillColor
        property bool flipped: root.isBottom
        onCChanged: requestPaint()
        onHeightChanged: requestPaint()
        onFlippedChanged: requestPaint()

        onPaint: {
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

    // ==================== MODE VERTIKAL (KIRI / KANAN) ====================

    TextMetrics {
        id: sideMetrics
        font.family: Theme.font
        font.pixelSize: 11
        text: root.controller.body !== "" ? root.controller.body : root.controller.summary
    }

    Rectangle {
        id: sideNotch
        visible: root.isVerticalEdge
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: root.isLeft ? parent.left : undefined
        anchors.right: root.isRight ? parent.right : undefined
        width: root.currentSideWidth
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
}

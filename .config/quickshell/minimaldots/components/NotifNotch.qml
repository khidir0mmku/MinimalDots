import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import ".."

Item {
    id: root

    required property var controller
    property string edge: "top" // "top" | "bottom" | "left" | "right"
    property color fillColor: Theme.barBgColor
    property int filletSize: Theme.hugRadius

    // Fixed surface budget constants (referenced by shell.qml's notchWin)
    readonly property int expandedWidthH: 416
    readonly property int maxExpandedHeightH: 376
    readonly property int maxWindowWidthH: 468
    readonly property int maxWindowHeightH: 400

    readonly property int expandedWidthV: 356
    readonly property int maxExpandedHeightV: 388
    readonly property int maxWindowWidthV: 380
    readonly property int maxWindowHeightV: 436

    readonly property bool isBottom: edge === "bottom"
    readonly property bool isLeft: edge === "left"
    readonly property bool isRight: edge === "right"
    readonly property bool isVerticalEdge: isLeft || isRight

    // Dual-axis Dynamic Island animation progress
    property real openProgress: controller.active ? 1.0 : 0.0
    Behavior on openProgress {
        NumberAnimation {
            duration: root.controller.active ? 280 : 210
            easing.type: root.controller.active ? Easing.OutCubic : Easing.InCubic
        }
    }

    property real expandProgress: controller.expanded ? 1.0 : 0.0
    Behavior on expandProgress {
        NumberAnimation {
            duration: root.controller.expanded ? 360 : 260
            easing.type: root.controller.expanded ? Easing.OutBack : Easing.InOutCubic
            easing.overshoot: root.controller.expanded ? 0.55 : 0.0
        }
    }

    readonly property real clampedOpen: Math.max(0, Math.min(1, openProgress))
    readonly property real clampedExpand: Math.max(0, Math.min(1, expandProgress))
    readonly property bool shown: openProgress > 0.001

    readonly property real openOpacity: Math.max(0, Math.min(1, (clampedOpen - 0.15) / 0.85))
    readonly property real compactOpacity: Math.max(0, Math.min(1, openOpacity * (1.0 - clampedExpand * 2.2)))
    readonly property real expandedOpacity: Math.max(0, Math.min(1, openOpacity * ((clampedExpand - 0.32) / 0.68)))

    readonly property color urgencyColor: controller.isCritical
        ? Theme.danger
        : (controller.isLow ? Theme.muted : Theme.primary)

    // Compact & expanded target dimensions (strictly acyclic)
    readonly property string compactTextH: controller.bodyPreview !== ""
        ? controller.bodyPreview
        : (controller.appName !== "" ? controller.appName : controller.summary)
    readonly property string compactThumbSource: controller.resolvedImage !== ""
        ? controller.resolvedImage
        : controller.resolvedAppIcon

    readonly property real compactExtrasWidthH:
        (compactThumbSource !== "" ? 22 : 12)
        + (controller.hasInlineReply ? 16 : 0)
        + (controller.actions.length > 0 ? 16 : 0)
        + (controller.queuedCount > 0 ? 28 : 0)
        + 26 // minimal X button
        + 28 // horizontal padding
    readonly property real compactWidthH: Math.max(
        210,
        Math.min(370, notifBodyMetrics.advanceWidth + compactExtrasWidthH)
    )
    readonly property real compactHeightH: controller.hasProgress ? 36 : 30
    readonly property real expandedHeightH: Math.min(
        maxExpandedHeightH,
        Math.max(96, expandedCardH.implicitHeight + 24)
    )
    readonly property real currentWidthH: Math.max(
        0,
        compactWidthH + (expandedWidthH - compactWidthH) * expandProgress
    )
    readonly property real currentHeightH: Math.max(
        0,
        (compactHeightH + (expandedHeightH - compactHeightH) * expandProgress) * openProgress
    )
    readonly property real currentFilletH: Math.min(filletSize, currentHeightH)

    readonly property real sideExtrasWidthV:
        (compactThumbSource !== "" ? 26 : 12)
        + (controller.hasInlineReply ? 15 : 0)
        + (controller.queuedCount > 0 ? 26 : 0)
        + 24 // minimal X button
        + 26 // horizontal padding
    readonly property real compactWidthV: Math.max(
        210,
        Math.min(280, Math.max(sideTitleMetrics.advanceWidth + sideExtrasWidthV, sideBodyMetrics.advanceWidth + 32))
    )
    readonly property real compactHeightV: controller.hasProgress ? 66 : 56
    readonly property real expandedHeightV: Math.min(
        maxExpandedHeightV,
        Math.max(120, expandedCardV.implicitHeight + 24)
    )
    readonly property real currentWidthV: Math.max(
        0,
        (compactWidthV + (expandedWidthV - compactWidthV) * expandProgress) * openProgress
    )
    readonly property real currentHeightV: Math.max(
        0,
        compactHeightV + (expandedHeightV - compactHeightV) * expandProgress
    )
    readonly property real currentFilletV: Math.min(filletSize, currentWidthV)

    // Reactive clickthrough mask rect (local coordinates, used by shell.qml)
    readonly property real interactiveX: isVerticalEdge ? sideNotch.x : notchBody.x
    readonly property real interactiveY: isVerticalEdge ? sideNotch.y : notchBody.y
    readonly property real interactiveWidth: isVerticalEdge ? sideNotch.width : notchBody.width
    readonly property real interactiveHeight: isVerticalEdge ? sideNotch.height : notchBody.height

    readonly property string collapseChevron: isBottom
        ? "󰅀"
        : (isLeft ? "󰅁" : (isRight ? "󰅂" : "󰅃"))

    visible: shown
    width: isVerticalEdge ? currentWidthV : (currentWidthH + (filletSize * 2))
    height: isVerticalEdge ? (currentHeightV + (filletSize * 2)) : currentHeightH

    onEdgeChanged: {
        leftFillet.requestPaint();
        rightFillet.requestPaint();
        topFillet.requestPaint();
        bottomFillet.requestPaint();
    }

    // ==================== SHARED SUB-COMPONENTS ====================

    component RoundedThumb: Item {
        id: thumbRoot
        property string source: ""
        property real size: 16
        property real thumbWidth: size
        property real thumbHeight: size
        property real radius: Math.min(6, Math.min(thumbWidth, thumbHeight) / 3)
        property bool crop: true

        width: thumbWidth
        height: thumbHeight
        implicitWidth: thumbWidth
        implicitHeight: thumbHeight

        Rectangle {
            anchors.fill: parent
            radius: thumbRoot.radius
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.5)
            visible: thumbImg.status !== Image.Ready
        }

        Image {
            id: thumbImg
            anchors.fill: parent
            source: thumbRoot.source
            fillMode: thumbRoot.crop ? Image.PreserveAspectCrop : Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            visible: false
            sourceSize.width: Math.max(1, Math.round(thumbRoot.thumbWidth * 2))
            sourceSize.height: Math.max(1, Math.round(thumbRoot.thumbHeight * 2))
        }

        Rectangle {
            id: thumbMask
            anchors.fill: parent
            radius: thumbRoot.radius
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            anchors.fill: thumbImg
            source: thumbImg
            visible: thumbImg.status === Image.Ready
            maskEnabled: true
            maskSource: thumbMask
        }
    }

    component CloseBtn: Item {
        id: closeRoot
        property int size: 18
        property int glyphSize: 9

        implicitWidth: size
        implicitHeight: size
        width: size
        height: size

        Rectangle {
            anchors.fill: parent
            radius: closeRoot.size / 2
            color: closeArea.containsMouse
                ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.14)
                : "transparent"
            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Text {
            anchors.centerIn: parent
            text: "✕"
            color: closeArea.containsMouse ? Theme.fg : Theme.muted
            font.family: Theme.font
            font.pixelSize: closeRoot.glyphSize
        }

        MouseArea {
            id: closeArea
            anchors.fill: parent
            anchors.margins: -3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.dismiss()
        }
    }

    component QueuePill: Rectangle {
        id: qPill
        visible: root.controller.queuedCount > 0
        implicitWidth: qText.implicitWidth + 10
        implicitHeight: 16
        radius: 8
        color: qArea.containsMouse
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)
            : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
        border.width: 1
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)

        Text {
            id: qText
            anchors.centerIn: parent
            text: "+" + root.controller.queuedCount
            color: Theme.primary
            font.family: Theme.font
            font.pixelSize: 9
            font.bold: true
        }

        MouseArea {
            id: qArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.nextQueued()
        }
    }

    component MetaChip: Rectangle {
        id: chip
        property string label: ""
        property color chipColor: Theme.muted
        property real bgAlpha: 0.12

        implicitWidth: chipText.implicitWidth + 10
        implicitHeight: 16
        radius: 6
        color: Qt.rgba(chip.chipColor.r, chip.chipColor.g, chip.chipColor.b, chip.bgAlpha)

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.chipColor
            font.family: Theme.font
            font.pixelSize: 9
            font.bold: true
        }
    }

    component UrgencyDot: Rectangle {
        id: uDot
        property real dotSize: 6
        property bool pulse: false

        implicitWidth: dotSize
        implicitHeight: dotSize
        radius: dotSize / 2
        color: root.urgencyColor

        property real pulseVal: 1.0
        opacity: pulse ? pulseVal : 1.0

        SequentialAnimation {
            id: dotPulseAnim
            running: uDot.pulse && uDot.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) uDot.pulseVal = 1.0

            NumberAnimation {
                target: uDot
                property: "pulseVal"
                to: 0.35
                duration: 650
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: uDot
                property: "pulseVal"
                to: 1.0
                duration: 650
                easing.type: Easing.InOutSine
            }
        }
    }

    component ExpandedCard: Item {
        id: card
        property real cardWidth: 392
        readonly property bool isWideBanner: imageProbe.status === Image.Ready
            && imageProbe.implicitWidth >= 140
            && imageProbe.implicitHeight > 0
            && (imageProbe.implicitWidth / imageProbe.implicitHeight) > 1.35
        readonly property bool hasAnyMeta: card.controller.category !== ""
            || card.controller.isTransient
            || card.controller.resident
            || card.controller.effectiveTimeoutMs === 0
        readonly property var controller: root.controller

        width: cardWidth
        implicitHeight: cardCol.implicitHeight

        Image {
            id: imageProbe
            visible: false
            source: card.controller.resolvedImage
            asynchronous: true
        }

        ColumnLayout {
            id: cardCol
            width: card.cardWidth
            spacing: 8

            // 1. Header row (click to collapse; +N cycles queue; X dismisses)
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(headerRow.implicitHeight, 20)

                    RowLayout {
                        id: headerRow
                        anchors.fill: parent
                        spacing: 6

                        RoundedThumb {
                            visible: card.controller.resolvedAppIcon !== ""
                            source: card.controller.resolvedAppIcon
                            size: 16
                            radius: 4
                            crop: false
                        }

                        UrgencyDot {
                            visible: card.controller.resolvedAppIcon === ""
                            dotSize: 7
                            pulse: card.controller.active && card.controller.isCritical
                        }

                        Text {
                            text: card.controller.appName !== ""
                                ? card.controller.appName
                                : (card.controller.desktopEntry !== "" ? card.controller.desktopEntry : "Notification")
                            color: Theme.muted
                            font.family: Theme.font
                            font.pixelSize: 10
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        MetaChip {
                            visible: card.controller.isCritical
                            label: "CRITICAL"
                            chipColor: Theme.danger
                            bgAlpha: 0.18
                        }

                        MetaChip {
                            visible: card.controller.isLow
                            label: "LOW"
                            chipColor: Theme.muted
                            bgAlpha: 0.14
                        }

                        Text {
                            visible: card.controller.receivedTime !== ""
                            text: card.controller.receivedTime
                            color: Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.72)
                            font.family: Theme.font
                            font.pixelSize: 10
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.controller.collapse()
                    }
                }

                QueuePill {}

                Item {
                    implicitWidth: 18
                    implicitHeight: 18
                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: chevArea.containsMouse
                            ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.1)
                            : "transparent"
                    }
                    Text {
                        anchors.centerIn: parent
                        text: root.collapseChevron
                        color: chevArea.containsMouse ? Theme.fg : Theme.muted
                        font.family: Theme.font
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: chevArea
                        anchors.fill: parent
                        anchors.margins: -2
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.controller.collapse()
                    }
                }

                CloseBtn {
                    size: 20
                    glyphSize: 10
                }
            }

            // 2. Content section (avatar/summary/scrollable rich body)
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                RoundedThumb {
                    visible: card.controller.resolvedImage !== "" && !card.isWideBanner
                    Layout.alignment: Qt.AlignTop
                    source: card.controller.resolvedImage
                    size: 46
                    radius: 10
                    crop: true
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: card.controller.summary
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.bold: true
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }

                    Flickable {
                        id: bodyFlick
                        visible: card.controller.formattedBody !== ""
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(bodyText.implicitHeight, 150)
                        contentWidth: width
                        contentHeight: bodyText.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: bodyText.implicitHeight > 150

                        Text {
                            id: bodyText
                            width: bodyFlick.width
                            text: card.controller.formattedBody
                            textFormat: Text.StyledText
                            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.86)
                            linkColor: Theme.primary
                            font.family: Theme.font
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            onLinkActivated: link => card.controller.openLink(link)
                        }
                    }
                }
            }

            // Wide landscape banner image
            RoundedThumb {
                visible: card.controller.resolvedImage !== "" && card.isWideBanner
                Layout.fillWidth: true
                thumbWidth: card.cardWidth
                thumbHeight: 112
                radius: 10
                source: card.controller.resolvedImage
                crop: true
            }

            // 3. Progress bar (from hints.value)
            RowLayout {
                visible: card.controller.hasProgress
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 4
                    radius: 2
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.9)
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: 2
                        width: parent.width * (card.controller.progressValue / 100.0)
                        color: root.urgencyColor
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }

                Text {
                    text: Math.round(card.controller.progressValue) + "%"
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 10
                }
            }

            // 4. Subtle metadata chips
            Flow {
                visible: card.hasAnyMeta
                Layout.fillWidth: true
                spacing: 5

                MetaChip {
                    visible: card.controller.category !== ""
                    label: card.controller.category
                    chipColor: Theme.muted
                    bgAlpha: 0.12
                }

                MetaChip {
                    visible: card.controller.isTransient
                    label: "Transient"
                    chipColor: Theme.muted
                    bgAlpha: 0.12
                }

                MetaChip {
                    visible: card.controller.resident
                    label: "Resident"
                    chipColor: Theme.primary
                    bgAlpha: 0.14
                }

                MetaChip {
                    visible: card.controller.effectiveTimeoutMs === 0
                    label: "Pinned"
                    chipColor: card.controller.isCritical ? Theme.danger : Theme.primary
                    bgAlpha: 0.14
                }
            }

            // 5. Action buttons
            Flow {
                id: actionsFlow
                visible: card.controller.actions.length > 0
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: card.controller.actions

                    delegate: Rectangle {
                        id: actBtn
                        required property var modelData
                        readonly property bool isDefault: modelData && modelData.identifier === "default"
                        readonly property string iconSrc: card.controller.resolveActionIcon(modelData)
                        readonly property string labelText: modelData
                            ? (modelData.text || (isDefault ? "Open" : modelData.identifier))
                            : ""

                        width: Math.min(actionsFlow.width, actRow.implicitWidth + 18)
                        height: 26
                        radius: 8
                        color: actArea.containsMouse
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, actBtn.isDefault ? 0.34 : 0.22)
                            : (actBtn.isDefault
                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                                : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.85))
                        border.width: 1
                        border.color: actBtn.isDefault
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.4)
                            : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.1)
                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            id: actRow
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, actionsFlow.width - 18)
                            spacing: 5

                            RoundedThumb {
                                visible: actBtn.iconSrc !== ""
                                source: actBtn.iconSrc
                                size: 13
                                radius: 3
                                crop: false
                            }

                            Text {
                                text: actBtn.labelText
                                color: actBtn.isDefault ? Theme.primary : Theme.fg
                                font.family: Theme.font
                                font.pixelSize: 10
                                font.bold: actBtn.isDefault
                                elide: Text.ElideRight
                                Layout.maximumWidth: Math.max(40, actionsFlow.width - (actBtn.iconSrc !== "" ? 38 : 20))
                            }
                        }

                        MouseArea {
                            id: actArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.controller.invokeAction(actBtn.modelData)
                        }
                    }
                }
            }

            // 6. Inline Reply input
            Rectangle {
                id: replyBox
                visible: card.controller.hasInlineReply
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 8
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.82)
                border.width: 1
                border.color: replyInput.activeFocus
                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                    : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 6

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            visible: replyInput.text === ""
                            text: card.controller.inlineReplyPlaceholder !== ""
                                ? card.controller.inlineReplyPlaceholder
                                : "Reply..."
                            color: Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.65)
                            font.family: Theme.font
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }

                        TextInput {
                            id: replyInput
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            color: Theme.fg
                            selectionColor: Theme.primary
                            selectedTextColor: Theme.bg
                            font.family: Theme.font
                            font.pixelSize: 11
                            clip: true

                            property bool _trackedFocus: false

                            function submit() {
                                if (card.controller.sendInlineReply(replyInput.text)) {
                                    replyInput.text = "";
                                }
                            }

                            onActiveFocusChanged: {
                                if (activeFocus && !_trackedFocus) {
                                    _trackedFocus = true;
                                    card.controller.adjustReplyFocus(1);
                                } else if (!activeFocus && _trackedFocus) {
                                    _trackedFocus = false;
                                    card.controller.adjustReplyFocus(-1);
                                }
                            }

                            Component.onDestruction: {
                                if (_trackedFocus) {
                                    _trackedFocus = false;
                                    card.controller.adjustReplyFocus(-1);
                                }
                            }

                            Keys.onReturnPressed: replyInput.submit()
                            Keys.onEnterPressed: replyInput.submit()
                            Keys.onEscapePressed: {
                                replyInput.focus = false;
                                card.controller.collapse();
                            }
                        }
                    }

                    Text {
                        visible: card.controller.replySentFeedback
                        text: "Sent"
                        color: Theme.primary
                        font.family: Theme.font
                        font.pixelSize: 9
                        font.bold: true
                    }

                    Rectangle {
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: 6
                        readonly property bool canSend: replyInput.text.trim() !== ""
                        color: canSend
                            ? (sendArea.containsMouse
                                ? Theme.primary
                                : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22))
                            : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒊"
                            color: parent.canSend
                                ? (sendArea.containsMouse ? Theme.bg : Theme.primary)
                                : Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.45)
                            font.family: Theme.font
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: sendArea
                            anchors.fill: parent
                            enabled: parent.canSend
                            hoverEnabled: true
                            cursorShape: parent.canSend ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: replyInput.submit()
                        }
                    }
                }

                Connections {
                    target: card.controller
                    function onNotifSequenceChanged() {
                        replyInput.text = "";
                    }
                    function onExpandedChanged() {
                        if (!card.controller.expanded) {
                            replyInput.focus = false;
                        }
                    }
                }
            }
        }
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
        width: root.currentWidthH
        height: root.currentHeightH
        clip: true
        color: root.fillColor
        topLeftRadius: root.isBottom ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0
        topRightRadius: root.isBottom ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0
        bottomLeftRadius: root.isBottom ? 0 : (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand)
        bottomRightRadius: root.isBottom ? 0 : (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand)

        Keys.onEscapePressed: root.controller.collapse()

        HoverHandler {
            id: hoverH
            property bool _trackedHover: false
            onHoveredChanged: {
                if (hovered && !_trackedHover) {
                    _trackedHover = true;
                    root.controller.adjustHover(1);
                } else if (!hovered && _trackedHover) {
                    _trackedHover = false;
                    root.controller.adjustHover(-1);
                }
            }
            Component.onDestruction: {
                if (_trackedHover) {
                    _trackedHover = false;
                    root.controller.adjustHover(-1);
                }
            }
        }

        TextMetrics {
            id: notifBodyMetrics
            font.family: Theme.font
            font.pixelSize: 11
            text: root.compactTextH
        }

        // Background click handler (left = expand, right = quick dismiss)
        MouseArea {
            anchors.fill: parent
            enabled: root.controller.active
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.controller.expanded ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.controller.dismiss();
                } else if (!root.controller.expanded) {
                    root.controller.expand();
                }
            }
        }

        // Compact horizontal content
        Column {
            id: compactContentH
            anchors.centerIn: parent
            anchors.verticalCenterOffset: (root.isBottom ? 1 : -1) * (1 - root.clampedOpen) * 4
            width: Math.max(0, parent.width - 20)
            spacing: 3
            opacity: root.compactOpacity
            visible: opacity > 0.01

            RowLayout {
                width: parent.width
                spacing: 6

                RoundedThumb {
                    visible: root.compactThumbSource !== ""
                    source: root.compactThumbSource
                    size: 16
                    radius: 4
                    crop: root.controller.resolvedImage !== ""
                }

                UrgencyDot {
                    visible: root.compactThumbSource === ""
                    dotSize: 6
                    pulse: root.controller.active && root.controller.isCritical
                }

                Text {
                    id: notifBodyText
                    Layout.fillWidth: true
                    text: root.compactTextH
                    color: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignLeft
                }

                Text {
                    visible: root.controller.hasInlineReply
                    text: "󰑚"
                    color: Theme.primary
                    font.family: Theme.font
                    font.pixelSize: 10
                }

                Text {
                    visible: root.controller.actions.length > 0 && !root.controller.hasInlineReply
                    text: "󰌑"
                    color: Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.8)
                    font.family: Theme.font
                    font.pixelSize: 10
                }

                QueuePill {}

                CloseBtn {
                    size: 18
                    glyphSize: 9
                }
            }

            // Compact inline progress bar (hints.value)
            Rectangle {
                visible: root.controller.hasProgress
                width: parent.width
                height: 2.5
                radius: 1.5
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.85)
                clip: true

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    radius: 1.5
                    width: parent.width * (root.controller.progressValue / 100.0)
                    color: root.urgencyColor
                }
            }
        }

        // Expanded Dynamic Island card (anchored away from height binding)
        ExpandedCard {
            id: expandedCardH
            cardWidth: root.expandedWidthH - 28
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: root.isBottom ? undefined : parent.top
            anchors.topMargin: 12
            anchors.bottom: root.isBottom ? parent.bottom : undefined
            anchors.bottomMargin: 12
            opacity: root.expandedOpacity
            visible: opacity > 0.01
            scale: 0.96 + 0.04 * root.clampedExpand
        }

        // Subtle outer-edge countdown / critical pinned accent line (never on bar seam)
        Rectangle {
            visible: root.controller.effectiveTimeoutMs > 0 || root.controller.isCritical
            anchors.left: parent.left
            anchors.bottom: root.isBottom ? undefined : parent.bottom
            anchors.top: root.isBottom ? parent.top : undefined
            height: 2
            width: root.controller.effectiveTimeoutMs > 0
                ? (parent.width * root.controller.timeoutProgress)
                : parent.width
            opacity: root.openOpacity * (root.controller.isCritical ? 0.72 : 0.45)
            color: root.urgencyColor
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
        text: root.compactTextH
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
        width: root.currentWidthV
        height: root.currentHeightV
        clip: true
        color: root.fillColor
        topLeftRadius: root.isRight ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0
        bottomLeftRadius: root.isRight ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0
        topRightRadius: root.isLeft ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0
        bottomRightRadius: root.isLeft ? (root.filletSize * Math.min(1, root.clampedOpen * 1.4) + 6 * root.clampedExpand) : 0

        Keys.onEscapePressed: root.controller.collapse()

        HoverHandler {
            id: hoverV
            property bool _trackedHover: false
            onHoveredChanged: {
                if (hovered && !_trackedHover) {
                    _trackedHover = true;
                    root.controller.adjustHover(1);
                } else if (!hovered && _trackedHover) {
                    _trackedHover = false;
                    root.controller.adjustHover(-1);
                }
            }
            Component.onDestruction: {
                if (_trackedHover) {
                    _trackedHover = false;
                    root.controller.adjustHover(-1);
                }
            }
        }

        // Background click handler (left = expand, right = quick dismiss)
        MouseArea {
            anchors.fill: parent
            enabled: root.controller.active
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.controller.expanded ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.controller.dismiss();
                } else if (!root.controller.expanded) {
                    root.controller.expand();
                }
            }
        }

        // Compact vertical content
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            spacing: 3
            opacity: root.compactOpacity
            visible: opacity > 0.01

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                RoundedThumb {
                    visible: root.compactThumbSource !== ""
                    source: root.compactThumbSource
                    size: 18
                    radius: 4
                    crop: root.controller.resolvedImage !== ""
                }

                UrgencyDot {
                    visible: root.compactThumbSource === ""
                    dotSize: 6
                    pulse: root.controller.active && root.controller.isCritical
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

                Text {
                    visible: root.controller.hasInlineReply
                    text: "󰑚"
                    color: Theme.primary
                    font.family: Theme.font
                    font.pixelSize: 10
                }

                QueuePill {}

                CloseBtn {
                    size: 18
                    glyphSize: 9
                }
            }

            Text {
                visible: root.controller.bodyPreview !== "" || root.controller.appName !== ""
                text: root.controller.bodyPreview !== "" ? root.controller.bodyPreview : root.controller.appName
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Rectangle {
                visible: root.controller.hasProgress
                Layout.fillWidth: true
                implicitHeight: 3
                radius: 1.5
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.85)
                clip: true

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    radius: 1.5
                    width: parent.width * (root.controller.progressValue / 100.0)
                    color: root.urgencyColor
                }
            }
        }

        // Expanded Dynamic Island card (vertical edge)
        ExpandedCard {
            id: expandedCardV
            cardWidth: root.expandedWidthV - 24
            anchors.left: root.isRight ? undefined : parent.left
            anchors.leftMargin: 12
            anchors.right: root.isRight ? parent.right : undefined
            anchors.rightMargin: 12
            anchors.top: parent.top
            anchors.topMargin: 12
            opacity: root.expandedOpacity
            visible: opacity > 0.01
            scale: 0.96 + 0.04 * root.clampedExpand
        }

        // Subtle outer-edge countdown / critical pinned accent line (never on bar seam)
        Rectangle {
            visible: root.controller.effectiveTimeoutMs > 0 || root.controller.isCritical
            anchors.top: parent.top
            anchors.right: root.isRight ? undefined : parent.right
            anchors.left: root.isRight ? parent.left : undefined
            width: 2
            height: root.controller.effectiveTimeoutMs > 0
                ? (parent.height * root.controller.timeoutProgress)
                : parent.height
            opacity: root.openOpacity * (root.controller.isCritical ? 0.72 : 0.45)
            color: root.urgencyColor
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

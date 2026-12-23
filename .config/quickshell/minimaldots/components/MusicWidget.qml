import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import ".."

Item {
    id: root

    required property var controller
    property bool vertical: false
    property bool enabledModule: true
    property int maxTitleWidth: 132

    readonly property bool isActive: enabledModule && controller !== null && controller.active && (controller.isPlaying || Theme.showMusicControls)
    readonly property bool showDetails: isActive && controller.isPlaying

    // Single animation progress (0 = collapsed, 1 = fully expanded)
    // Expand (width/height transition) + fade-in with smooth ease-out easing
    property real progress: isActive ? 1.0 : 0.0
    Behavior on progress {
        NumberAnimation {
            duration: root.isActive ? 380 : 280
            easing.type: root.isActive ? Easing.OutCubic : Easing.InOutCubic
        }
    }

    // Detail animation progress (cover, title, time): smoothly hides when paused
    property real detailProgress: showDetails ? 1.0 : 0.0
    Behavior on detailProgress {
        NumberAnimation {
            duration: root.showDetails ? 320 : 240
            easing.type: root.showDetails ? Easing.OutCubic : Easing.InOutCubic
        }
    }

    readonly property bool shown: progress > 0.005
    readonly property bool detailsShown: detailProgress > 0.01
    readonly property int coverSize: vertical
        ? Math.max(20, Math.min(28, Theme.barThickness - 10))
        : Math.max(16, Math.min(22, Theme.barThickness - 6))
    readonly property real contentOpacity: Math.max(0.0, Math.min(1.0, (progress - 0.12) / 0.88))
    readonly property real detailOpacity: Math.max(0.0, Math.min(1.0, (detailProgress - 0.1) / 0.9))

    // Target full size before expand animation
    readonly property real targetWidth: vertical ? Math.max(28, Theme.barThickness - 6) : Math.ceil(horizRow.implicitWidth + 14)
    readonly property real targetHeight: vertical ? Math.ceil(vertCol.implicitHeight + 12) : Math.max(18, Theme.barThickness - 4)

    visible: shown
    clip: true
    implicitWidth: vertical ? targetWidth : (targetWidth * progress)
    implicitHeight: vertical ? (targetHeight * progress) : targetHeight
    width: implicitWidth
    height: implicitHeight

    // Hidden cover art source for pill glow effect derived from album art
    Image {
        id: glowCoverSrc
        visible: false
        anchors.fill: parent
        source: root.controller && root.controller.coverUrl ? root.controller.coverUrl : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        sourceSize.width: 48
        sourceSize.height: 48
    }

    // Subtle background pill when music is active (+ album art glow when enabled)
    Rectangle {
        id: pillBg
        anchors.centerIn: parent
        width: root.vertical ? root.targetWidth : root.width
        height: root.vertical ? root.height : root.targetHeight
        radius: Math.min(10, Math.min(width, height) / 2)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.musicGlow ? 0.35 : 0.22)
        border.width: 1
        opacity: root.contentOpacity
        clip: true

        // Album-art glow layer (GPU-accelerated via MultiEffect)
        Rectangle {
            id: pillClipMask
            anchors.fill: parent
            radius: pillBg.radius
            visible: false
            layer.enabled: true
        }

        // Glow from album cover
        MultiEffect {
            id: albumGlowEffect
            anchors.fill: parent
            visible: Theme.musicGlow && glowCoverSrc.status === Image.Ready
            source: glowCoverSrc
            blurEnabled: true
            blur: 1.0
            blurMax: 32
            saturation: 0.55
            brightness: 0.08
            opacity: 0.58
            maskEnabled: true
            maskSource: pillClipMask
        }

        // Subtle fallback glow using Theme.primary when no album cover is available
        Rectangle {
            anchors.fill: parent
            radius: pillBg.radius
            visible: Theme.musicGlow && glowCoverSrc.status !== Image.Ready
            gradient: Gradient {
                orientation: root.vertical ? Gradient.Vertical : Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28) }
                GradientStop { position: 0.5; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.08) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28) }
            }
        }
    }

    // Rounded cover art component with music icon fallback
    component CoverArt: Item {
        id: coverRoot
        property int size: root.coverSize
        width: size
        height: size
        implicitWidth: size
        implicitHeight: size

        Rectangle {
            id: coverBg
            anchors.fill: parent
            radius: Math.min(6, size / 4)
            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)

            Text {
                anchors.centerIn: parent
                visible: coverImg.status !== Image.Ready
                text: "󰎆"
                color: Theme.primary
                font.family: Theme.font
                font.pixelSize: Math.max(10, size - 6)
            }
        }

        Image {
            id: coverImg
            anchors.fill: parent
            source: root.controller && root.controller.coverUrl ? root.controller.coverUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            visible: false
            sourceSize.width: size * 2
            sourceSize.height: size * 2
        }

        Rectangle {
            id: coverMask
            anchors.fill: parent
            radius: Math.min(6, size / 4)
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            anchors.fill: coverImg
            source: coverImg
            visible: coverImg.status === Image.Ready
            maskEnabled: true
            maskSource: coverMask
        }
    }

    // Small playback control button (previous / play-pause / next)
    component CtrlBtn: Item {
        id: btn
        property string glyph: ""
        property bool enabledCtrl: true
        property bool accent: false
        signal clicked()

        implicitWidth: 16
        implicitHeight: 16

        Rectangle {
            anchors.fill: parent
            radius: 4
            color: btnArea.containsMouse && btn.enabledCtrl
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.2)
                : "transparent"
        }

        Text {
            anchors.centerIn: parent
            text: btn.glyph
            color: !btn.enabledCtrl
                ? Qt.rgba(Theme.muted.r, Theme.muted.g, Theme.muted.b, 0.4)
                : (btn.accent ? Theme.primary : Theme.fg)
            font.family: Theme.font
            font.pixelSize: btn.accent ? 12 : 11
        }

        MouseArea {
            id: btnArea
            anchors.fill: parent
            enabled: btn.enabledCtrl
            hoverEnabled: true
            cursorShape: btn.enabledCtrl ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: btn.clicked()
        }
    }

    // ==================== HORIZONTAL MODE (TOP / BOTTOM) ====================
    Row {
        id: horizRow
        visible: !root.vertical
        anchors.centerIn: parent
        spacing: 7
        opacity: root.contentOpacity
        scale: 0.94 + (0.06 * root.progress)

        Item {
            visible: Theme.showMusicCover && root.detailsShown
            anchors.verticalCenter: parent.verticalCenter
            width: root.coverSize * root.detailProgress
            height: root.coverSize
            clip: true
            opacity: root.detailOpacity

            CoverArt {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                size: root.coverSize
            }
        }

        Item {
            visible: root.detailsShown && horizTitle.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(horizTitleMetrics.advanceWidth + 2, root.maxTitleWidth) * root.detailProgress
            height: horizTitle.implicitHeight
            clip: true
            opacity: root.detailOpacity

            Text {
                id: horizTitle
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.controller ? root.controller.title : ""
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Math.max(10, Theme.fontSize - 1)
                font.bold: true
                elide: Text.ElideRight
                width: Math.min(horizTitleMetrics.advanceWidth + 2, root.maxTitleWidth)
                verticalAlignment: Text.AlignVCenter
            }
        }

        TextMetrics {
            id: horizTitleMetrics
            font: horizTitle.font
            text: horizTitle.text
        }

        Item {
            visible: Theme.showMusicTime && root.detailsShown && root.controller && root.controller.timeText !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: horizTimeMetrics.advanceWidth * root.detailProgress
            height: horizTime.implicitHeight
            clip: true
            opacity: root.detailOpacity

            Text {
                id: horizTime
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.controller ? root.controller.timeText : ""
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: Math.max(9, Theme.fontSize - 2)
                verticalAlignment: Text.AlignVCenter
            }
        }

        TextMetrics {
            id: horizTimeMetrics
            font: horizTime.font
            text: horizTime.text
        }

        Row {
            visible: Theme.showMusicControls
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            CtrlBtn {
                glyph: "󰒮"
                enabledCtrl: root.controller ? root.controller.canGoPrevious : false
                onClicked: if (root.controller) root.controller.previous()
            }

            CtrlBtn {
                glyph: root.controller && root.controller.isPlaying ? "󰏤" : "󰐊"
                accent: true
                enabledCtrl: root.controller ? root.controller.canTogglePlaying : false
                onClicked: if (root.controller) root.controller.togglePlaying()
            }

            CtrlBtn {
                glyph: "󰒭"
                enabledCtrl: root.controller ? root.controller.canGoNext : false
                onClicked: if (root.controller) root.controller.next()
            }
        }
    }

    // ==================== VERTICAL MODE (LEFT / RIGHT) ====================
    Column {
        id: vertCol
        visible: root.vertical
        anchors.centerIn: parent
        spacing: 6
        opacity: root.contentOpacity
        scale: 0.94 + (0.06 * root.progress)

        Item {
            visible: Theme.showMusicCover && root.detailsShown
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.coverSize
            height: root.coverSize * root.detailProgress
            clip: true
            opacity: root.detailOpacity

            CoverArt {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                size: root.coverSize
            }
        }

        // Rotated title (-90°) for vertical bar mode
        Item {
            id: vertTitleBox
            visible: root.detailsShown && vertTitleText.text !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property real maxLen: 112
            readonly property real fullHeight: Math.min(vertTitleMetrics.advanceWidth + 4, maxLen)
            width: Math.max(16, Theme.fontSize + 4)
            height: fullHeight * root.detailProgress
            clip: true
            opacity: root.detailOpacity

            TextMetrics {
                id: vertTitleMetrics
                font: vertTitleText.font
                text: vertTitleText.text
            }

            Text {
                id: vertTitleText
                anchors.centerIn: parent
                width: vertTitleBox.fullHeight
                text: root.controller ? root.controller.title : ""
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Math.max(10, Theme.fontSize - 2)
                font.bold: true
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                rotation: -90
            }
        }

        Item {
            visible: Theme.showMusicTime && root.detailsShown && root.controller && root.controller.shortTimeText !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: vertTime.implicitWidth
            height: vertTime.implicitHeight * root.detailProgress
            clip: true
            opacity: root.detailOpacity

            Text {
                id: vertTime
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.controller ? root.controller.shortTimeText : ""
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 9
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Column {
            visible: Theme.showMusicControls
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            CtrlBtn {
                anchors.horizontalCenter: parent.horizontalCenter
                glyph: "󰒮"
                enabledCtrl: root.controller ? root.controller.canGoPrevious : false
                onClicked: if (root.controller) root.controller.previous()
            }

            CtrlBtn {
                anchors.horizontalCenter: parent.horizontalCenter
                glyph: root.controller && root.controller.isPlaying ? "󰏤" : "󰐊"
                accent: true
                enabledCtrl: root.controller ? root.controller.canTogglePlaying : false
                onClicked: if (root.controller) root.controller.togglePlaying()
            }

            CtrlBtn {
                anchors.horizontalCenter: parent.horizontalCenter
                glyph: "󰒭"
                enabledCtrl: root.controller ? root.controller.canGoNext : false
                onClicked: if (root.controller) root.controller.next()
            }
        }
    }
}

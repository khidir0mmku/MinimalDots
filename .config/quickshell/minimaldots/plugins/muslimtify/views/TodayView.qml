import QtQuick
import QtQuick.Layouts
import "../../.."
import "../lib/Model.js" as Model
import "../components"

// Next prayer on a card, today's times with per-prayer switches for the
// notification and the adhan, and the project links.
Column {
    id: root

    required property var service
    signal settingsRequested()
    signal linkRequested(string url)

    readonly property int nowMinutes: service.nowMinutes
    readonly property var next: service.next

    spacing: 8

    PanelHeader {
        width: parent.width
        title: "Muslimtify"
        meta: root.service.scheduleError !== "" ? root.service.scheduleError : Model.subtitle(root.service.now, root.service.config)
        metaIsError: root.service.scheduleError !== ""
        onRefreshClicked: root.service.refresh()
        onSettingsClicked: root.settingsRequested()
    }

    StyledText {
        width: parent.width
        visible: root.service.missing
        text: "muslimtify not found. Install it from " + Model.LINKS.website
        color: Theme.muted
        wrapMode: Text.WordWrap
    }

    // Next prayer: its time, the time left, and progress since the previous prayer.
    Rectangle {
        width: parent.width
        height: card.implicitHeight + 20
        visible: !root.service.missing && !!root.next
        radius: 8
        color: Theme.surface

        Column {
            id: card
            x: 10
            y: 10
            width: parent.width - 20
            spacing: 4

            SectionLabel {
                text: root.next ? "Next · " + Model.title(root.next.name) + (root.next.isTomorrow ? " tomorrow" : "") : ""
            }

            Item {
                width: parent.width
                implicitHeight: time.implicitHeight

                StyledText {
                    id: time
                    text: root.next ? root.next.time : ""
                    font.pixelSize: Theme.fontSize + 8
                    font.bold: true
                }
                StyledText {
                    anchors { right: parent.right; baseline: time.baseline }
                    text: root.next ? "in " + Model.formatDuration(root.next.remaining) : ""
                    color: Theme.primary
                }
            }

            Meter {
                width: parent.width
                value: root.next ? root.next.progress : 0
            }
        }
    }

    SectionLabel {
        visible: !root.service.missing && !!root.service.today
        leftPadding: 6
        topPadding: 4
        text: "Today"
    }

    Repeater {
        model: !root.service.missing && root.service.today ? root.service.today.prayers : []

        Rectangle {
            id: row

            required property var modelData
            readonly property var prayerConfig: root.service.config.prayers[modelData.name]
            readonly property string status: Model.prayerState(modelData, root.next, root.nowMinutes)
            readonly property bool isNext: status === "next"
            readonly property color textColor: isNext ? Theme.primary : status === "past" ? Theme.muted : Theme.fg

            width: parent.width
            height: 30
            radius: 6
            color: isNext ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) : "transparent"

            RowLayout {
                anchors { fill: parent; leftMargin: 10; rightMargin: 4 }
                spacing: 4

                StyledText {
                    Layout.preferredWidth: Model.PRAYER_NAME_WIDTH
                    text: Model.title(row.modelData.name)
                    color: row.textColor
                    font.bold: row.isNext
                }
                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData.time
                    color: row.textColor
                    font.bold: row.isNext
                }
                IconButton {
                    icon: row.prayerConfig.enabled ? Model.ICONS.bell : Model.ICONS.bellOff
                    iconColor: row.prayerConfig.enabled ? Theme.fg : Theme.muted
                    onClicked: root.service.setPrayerEnabled(row.modelData.name, !row.prayerConfig.enabled)
                }
                IconButton {
                    icon: row.prayerConfig.adhan_enabled ? Model.ICONS.adhan : Model.ICONS.adhanOff
                    iconColor: row.prayerConfig.adhan_enabled ? Theme.fg : Theme.muted
                    onClicked: root.service.setAdhan(row.modelData.name, !row.prayerConfig.adhan_enabled)
                }
            }
        }
    }

    Rectangle {
        visible: !root.service.missing
        width: parent.width
        height: 1
        color: Theme.surface
    }

    // The GitHub and website links, right-aligned.
    Row {
        visible: !root.service.missing
        anchors.right: parent.right
        spacing: 12

        Repeater {
            model: [
                { icon: Model.ICONS.github, label: "Star on GitHub", url: Model.LINKS.github },
                { icon: Model.ICONS.website, label: "Website", url: Model.LINKS.website }
            ]

            StyledText {
                id: link

                required property var modelData

                text: modelData.icon + " " + modelData.label
                color: mouse.containsMouse ? Theme.primary : Theme.muted
                font.pixelSize: Math.max(9, Theme.fontSize - 1)

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.linkRequested(link.modelData.url)
                }
            }
        }
    }
}

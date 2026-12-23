import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."
import "views"

// MinimalDots popup panel for Muslimtify.
// Keys: s switches between today & settings, r refreshes, Esc goes back then closes.
PanelWindow {
    id: root

    required property var service
    property bool open: false
    property bool settingsOpen: false

    readonly property int panelWidth: root.settingsOpen ? 400 : 320
    readonly property int panelPadding: 14

    function toggle() {
        root.open = !root.open
    }

    function dismiss() {
        root.open = false
    }

    function setSettingsOpen(value) {
        root.settingsOpen = value
        if (value && root.service) root.service.loadTimezones()
        keys.forceActiveFocus()
    }

    function openLink(url) {
        Quickshell.execDetached(["xdg-open", url])
        root.dismiss()
    }

    visible: root.open
    color: "transparent"
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: Theme.barPosition === "top"
        bottom: Theme.barPosition === "bottom"
        left: Theme.barPosition === "left" || Theme.barPosition === "top" || Theme.barPosition === "bottom"
        right: Theme.barPosition === "right"
    }

    margins {
        top: Theme.barPosition === "top" ? (Theme.marginTop + Theme.barThickness + 6) : (Theme.isVertical ? Theme.marginSide + 8 : 0)
        bottom: Theme.barPosition === "bottom" ? (Theme.marginTop + Theme.barThickness + 6) : 0
        left: Theme.barPosition === "left" ? (Theme.marginTop + Theme.barThickness + 6) : (Theme.isVertical ? 0 : Theme.marginSide + 8)
        right: Theme.barPosition === "right" ? (Theme.marginTop + Theme.barThickness + 6) : 0
    }

    implicitWidth: root.panelWidth
    implicitHeight: Math.min(card.implicitHeight, 620)

    onOpenChanged: {
        if (root.open) {
            Qt.callLater(() => keys.forceActiveFocus())
        } else {
            root.settingsOpen = false
        }
    }

    Rectangle {
        id: card
        width: root.panelWidth
        implicitHeight: keys.implicitHeight + (root.panelPadding * 2)
        radius: Theme.floating ? Theme.radius : 10
        color: Theme.barBgColor
        border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)
        border.width: 1

        Item {
            id: keys
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.panelPadding
            implicitHeight: page.item ? page.item.implicitHeight : 0
            focus: true

            Keys.onPressed: event => {
                const key = event.text.toLowerCase()
                if (event.key === Qt.Key_Escape) {
                    if (root.settingsOpen) root.setSettingsOpen(false)
                    else root.dismiss()
                } else if (key === "s") {
                    root.setSettingsOpen(!root.settingsOpen)
                } else if (key === "r") {
                    if (root.service) root.service.refresh()
                } else {
                    return
                }
                event.accepted = true
            }

            Loader {
                id: page
                width: parent.width
                sourceComponent: root.settingsOpen ? settingsPage : todayPage
            }
        }
    }

    Component {
        id: todayPage

        TodayView {
            service: root.service
            onSettingsRequested: root.setSettingsOpen(true)
            onLinkRequested: url => root.openLink(url)
        }
    }

    Component {
        id: settingsPage

        SettingsView {
            service: root.service
            onCloseRequested: root.setSettingsOpen(false)
        }
    }
}

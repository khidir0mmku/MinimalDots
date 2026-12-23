import QtQuick
import QtQuick.Layouts
import "../../.."
import "../lib/Model.js" as Model

// Logo, title and subtitle, with the refresh and settings buttons on the
// right. Shared by both pages.
RowLayout {
    id: root

    property string title
    property string meta
    property bool metaIsError: false
    property bool settingsOpen: false
    signal refreshClicked()
    signal settingsClicked()

    spacing: 10

    Image {
        Layout.preferredWidth: Model.LOGO_SIZE
        Layout.preferredHeight: Model.LOGO_SIZE
        source: Qt.resolvedUrl("../assets/muslimtify.webp")
        sourceSize: Qt.size(2 * Model.LOGO_SIZE, 2 * Model.LOGO_SIZE)
        fillMode: Image.PreserveAspectFit
        mipmap: true
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            text: root.title
            font.bold: true
        }
        StyledText {
            Layout.fillWidth: true
            text: root.meta
            color: root.metaIsError ? Theme.danger : Theme.muted
            font.pixelSize: Math.max(9, Theme.fontSize - 2)
            elide: Text.ElideRight
        }
    }

    IconButton {
        icon: Model.ICONS.refresh
        onClicked: root.refreshClicked()
    }

    IconButton {
        icon: Model.ICONS.settings
        filled: root.settingsOpen
        onClicked: root.settingsClicked()
    }
}

import Quickshell
import QtQuick
import QtQuick.Layouts

FloatingWindow {
    id: win
    property bool isOpen: false
    readonly property string repoUrl: "https://github.com/khidir0mmku/MinimalDots"

    title: "MinimalDots About"
    width: 340
    height: 220
    implicitWidth: 340
    implicitHeight: 220
    minimumSize: Qt.size(300, 200)
    visible: win.isOpen
    color: Theme.bg

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12

        // --- Header ---
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "About"
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 11
                Layout.fillWidth: true
            }

            Rectangle {
                implicitWidth: 26
                implicitHeight: 26
                radius: 6
                color: Theme.surface

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: Theme.fg
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.isOpen = false
                }
            }
        }

        // --- Main content ---
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Item { Layout.fillHeight: true }

            Text {
                text: "MinimalDots"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: 20
                font.bold: true
                Layout.alignment: Qt.AlignHCenter
            }

            Text {
                text: "Hyprland • Quickshell • Matugen"
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 11
                Layout.alignment: Qt.AlignHCenter
            }

            Item { Layout.preferredHeight: 8 }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 168
                implicitHeight: 34
                radius: 8
                color: ghArea.containsMouse ? Theme.primary : Theme.surface
                border.color: Theme.primary
                border.width: 1

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰊤"
                        color: ghArea.containsMouse ? Theme.bg : Theme.primary
                        font.family: Theme.font
                        font.pixelSize: 14
                    }

                    Text {
                        text: "GitHub"
                        color: ghArea.containsMouse ? Theme.bg : Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                MouseArea {
                    id: ghArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["xdg-open", win.repoUrl])
                }
            }

            Text {
                text: "github.com/khidir0mmku/MinimalDots"
                color: Theme.muted
                font.family: Theme.font
                font.pixelSize: 10
                Layout.alignment: Qt.AlignHCenter
            }

            Item { Layout.fillHeight: true }
        }
    }
}

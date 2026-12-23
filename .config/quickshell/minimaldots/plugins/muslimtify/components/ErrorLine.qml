import QtQuick
import "../../.."

// One line of error text. Hidden while empty.
StyledText {
    visible: text !== ""
    color: Theme.danger
    font.pixelSize: Math.max(9, Theme.fontSize - 2)
    wrapMode: Text.WordWrap
}

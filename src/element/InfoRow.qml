import QtQuick
import QtQuick.Layouts
import qs.theme

RowLayout {
    id: root

    readonly property var theme: Themes.active

    property string label
    property string value

    Layout.fillWidth: true
    spacing: 8

    Text {
        text: root.label
        color: theme.textColor2
        font.pixelSize: 11
    }

    Item { Layout.fillWidth: true }

    Text {
        text: root.value
        color: theme.textColor
        font.pixelSize: 11
        elide: Text.ElideRight
    }
}

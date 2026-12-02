import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.element
import qs.theme
import qs.services.sound
import qs.i18n

// Tooltip content for one audio direction (input or output):
// current device volume + mute, available devices with switching.
Rectangle {
    id: root
    readonly property var theme: Themes.active

    // false = output (sink), true = microphone (input source)
    property bool isInput: false

    readonly property var node: isInput ? Sound.inputNode : Sound.outputNode
    readonly property var devices: isInput ? Sound.inputDevices : Sound.outputDevices
    readonly property bool muted: isInput ? Sound.inputMuted : Sound.outputMuted
    readonly property int volume: isInput ? Sound.inputVolume : Sound.outputVolume
    readonly property string activeSymbol: isInput ? Sound.getInputSymbol() : Sound.getOutputSymbol()

    color: theme.backgroundColor
    radius: theme.borderRadius
    implicitWidth: 300
    implicitHeight: content.implicitHeight + root.marginPx * 2

    readonly property int marginPx: theme.margin

    function setVolumePercent(percent) {
        if (isInput) Sound.setInputVolume(percent);
        else Sound.setOutputVolume(percent);
    }

    function toggleMuted() {
        if (isInput) Sound.toggleInputMuted();
        else Sound.toggleOutputMuted();
    }

    function selectDevice(device) {
        if (isInput) Sound.setInputDevice(device);
        else Sound.setOutputDevice(device);
    }

    ColumnLayout {
        id: content
        spacing: 8
        anchors.fill: parent
        anchors.margins: root.marginPx

        // --- Header: title + mute toggle ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            StyledText {
                Layout.fillWidth: true
                text: root.isInput ? I18n.t("ui.microphone") : I18n.t("ui.output")
                font.pixelSize: 14
            }
        }

        // --- Volume control for the active device ---
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            SymbolButton {
                symbol: root.activeSymbol
                opacity: root.node ? 1 : 0.4
                onClicked: root.toggleMuted()
            }

            Slider {
                id: volumeSlider
                Layout.fillWidth: true
                from: 0
                to: 100
                value: root.volume
                enabled: root.node !== null && root.node?.audio != null

                onMoved: root.setVolumePercent(Math.round(value))

                background: Rectangle {
                    x: volumeSlider.leftPadding
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    implicitWidth: 200
                    implicitHeight: 6
                    width: volumeSlider.availableWidth
                    height: implicitHeight
                    radius: height / 2
                    color: root.theme.opacity(root.theme.textColor2, 0.2)

                    Rectangle {
                        width: volumeSlider.visualPosition * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: root.muted ? root.theme.textColor2 : root.theme.textColor
                    }
                }

                handle: Rectangle {
                    x: volumeSlider.leftPadding + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                    y: volumeSlider.topPadding + volumeSlider.availableHeight / 2 - height / 2
                    implicitWidth: 18
                    implicitHeight: 18
                    radius: width / 2
                    color: "#ffffff"
                    border.width: 2
                    border.color: root.muted ? root.theme.textColor2 : root.theme.textColor
                }
            }

            StyledText {
                text: `${root.volume}%`
                color: root.theme.textColor2
                font.pixelSize: 12
                Layout.preferredWidth: 36
                horizontalAlignment: Text.AlignRight
            }
        }

        // --- Available devices with switching ---
        StyledText {
            Layout.fillWidth: true
            text: I18n.t("ui.devices")
            color: root.theme.textColor2
            font.pixelSize: 12
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.devices.length === 0
            text: I18n.t("ui.noDevices")
            color: root.theme.textColor2
            font.pixelSize: 12
        }

        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(devicesColumn.implicitHeight, 200)
            visible: root.devices.length > 0
            clip: true

            Column {
                id: devicesColumn
                width: scroll.availableWidth
                spacing: 2

                Repeater {
                    model: root.devices

                    delegate: Rectangle {
                        id: deviceRow
                        required property var modelData

                        readonly property bool isActive: modelData === root.node
                        readonly property bool hovered: mouse.containsMouse

                        width: devicesColumn.width
                        implicitHeight: 34
                        radius: root.theme.borderRadius
                        color: isActive
                            ? root.theme.opacity(root.theme.textColor, 0.15)
                            : (hovered ? root.theme.opacity(root.theme.textColor, 0.08) : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 6

                            StyledText {
                                Layout.fillWidth: true
                                text: Sound.deviceName(deviceRow.modelData)
                                font.pixelSize: 13
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.selectDevice(deviceRow.modelData)
                        }
                    }
                }
            }
        }
    }
}

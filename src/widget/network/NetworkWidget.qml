import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import qs.element
import qs.theme
import qs.i18n
import qs.utils
import qs.services.network

StyledPopup {
    id: root

    readonly property var theme: Themes.active
    property bool ipHidden: true

    signal copyIpRequested()

    contentItem: WrapperRectangle {
        color: theme.backgroundColor2
        radius: theme.borderRadius
        margin: theme.margin

        ColumnLayout {
            spacing: 4

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: infoLayout.implicitHeight + 24
                radius: 11
                color: theme.backgroundColor

                ColumnLayout {
                    id: infoLayout

                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 9

                    Text {
                        text: I18n.t("network.ip")
                        color: theme.textColor2
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: ipHidden ? "**.**.**.**" : IpInfo.ip
                            color: theme.textColor
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                            font.family: "monospace"

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.ipHidden = !ipHidden
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        ToolButton {
                            text: "⧉"
                            onClicked: root.copyIpRequested()

                            contentItem: Text {
                                text: parent.text
                                color: theme.interactiveColor
                                font.pixelSize: 19
                            }

                            background: Rectangle {
                                color: parent.hovered
                                    ? theme.opacity(theme.textColor, 0.15) : "transparent"
                                radius: 6
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: theme.opacity(theme.textColor2, 0.2)
                    }

                    InfoRow {
                        label: I18n.t("network.country")
                        value: `${IpInfo.country}, ${IpInfo.city} (${IpInfo.countryCode})`
                    }

                    InfoRow {
                        label: I18n.t("network.timezone")
                        value: IpInfo.timezone
                    }

                    InfoRow {
                        label: I18n.t("network.isp")
                        value: IpInfo.isp
                    }
                }
            }

            // Spacer
            Item {
                implicitHeight: 8
            }

            Item {
                id: wifiSection

                readonly property var theme: Themes.active
                readonly property bool wifiEnabled: Network.type === NetworkType.WIFI

                Layout.fillWidth: true
                Layout.preferredWidth: 360
                Layout.preferredHeight: 420

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Text {
                            text: "Wi-Fi Networks"
                            font.pixelSize: 14
                            font.bold: true
                            Layout.fillWidth: true
                            color: theme.interactiveColor
                        }

                        Rectangle {
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 26
                            radius: height / 2
                            color: wifiSection.wifiEnabled
                                ? theme.interactiveColor
                                : theme.textColor2

                            Rectangle {
                                width: 20
                                height: 20
                                radius: 10
                                y: 3
                                x: wifiSection.wifiEnabled
                                    ? parent.width - width - 3
                                    : 3
                                color: theme.backgroundColor

                                Behavior on x { NumberAnimation { duration: 150 } }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Wifi.toggleWifi()
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            radius: 8

                            color: refreshMouseArea.containsMouse
                                ? theme.interactiveColor
                                : theme.backgroundColor2

                            Text {
                                id: wifiScanIcon
                                anchors.centerIn: parent
                                text: "󰑐"

                                font.pixelSize: 20
                                color: refreshMouseArea.containsMouse
                                    ? theme.backgroundColor
                                    : (Wifi.scanning
                                        ? theme.textColor
                                        : theme.interactiveColor)

                                RotationAnimator on rotation {
                                    from: 0; to: 360
                                    duration: 900
                                    loops: Animation.Infinite
                                    running: Wifi.scanning
                                }
                            }

                            MouseArea {
                                id: refreshMouseArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Wifi.rescan()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: messageText.visible ? 40 : 0
                        visible: messageText.visible
                        radius: 8

                        color: Wifi.lastErrorMessage !== ""
                            ? theme.red
                            : theme.interactiveColor

                        border.color: Wifi.lastErrorMessage !== ""
                            ? theme.red
                            : theme.interactiveColor

                        border.width: 1

                        Text {
                            id: messageText
                            anchors.centerIn: parent

                            text: Wifi.lastErrorMessage !== ""
                                ? Wifi.lastErrorMessage
                                : (Wifi.message === "ok"
                                    ? "Connected successfully!"
                                    : "")

                            visible: text !== ""
                            color: theme.backgroundColor
                            font.pixelSize: 13
                        }

                        Behavior on Layout.preferredHeight {
                            NumberAnimation { duration: 150 }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Wifi.active ? 70 : 0
                        visible: Wifi.active
                        radius: 10

                        color: theme.backgroundColor
                        border.color: theme.interactiveColor
                        border.width: 2

                        Item {
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: Wifi.active
                                        ? Wifi.active.name
                                        : ""
                                    font.bold: true
                                    color: theme.textColor
                                }

                                Text {
                                    text: "Connected"
                                    font.pixelSize: 12
                                    color: theme.interactiveColor
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 90
                                Layout.preferredHeight: 32
                                Layout.alignment: Qt.AlignRight
                                radius: 6

                                color: disconnectMouseArea.containsMouse
                                    ? theme.interactiveColor
                                    : theme.backgroundColor

                                border.color: theme.interactiveColor
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: "Disconnect"
                                    color: disconnectMouseArea.containsMouse
                                        ? theme.backgroundColor
                                        : theme.interactiveColor
                                }

                                MouseArea {
                                    id: disconnectMouseArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: Wifi.disconnect()
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: theme.backgroundColor

                        ScrollView {
                            anchors.fill: parent
                            anchors.margins: 6

                            ColumnLayout {
                                width: parent.width
                                spacing: 6

                                Repeater {
                                    model: Wifi.connections
                                        .filter(c => c.type === "wifi")
                                        .sort((a, b) => {
                                        if (a.active && !b.active) return -1
                                        if (!a.active && b.active) return 1
                                        return b.strength - a.strength
                                    })

                                    delegate: Rectangle {
                                        id: netItem
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: isConnecting ? 64 : 56
                                        radius: 8

                                        property bool isConnecting: Wifi.connecting
                                            && modelData.name === Wifi.lastNetworkAttempt

                                        color: networkMouseArea.containsMouse
                                            ? theme.backgroundColor
                                            : "transparent"

                                        Behavior on Layout.preferredHeight {
                                            NumberAnimation { duration: 150 }
                                        }

                                        MouseArea {
                                            id: networkMouseArea
                                            anchors.fill: parent
                                            hoverEnabled: true

                                            onClicked: {
                                                if (!modelData.active && !isConnecting) {
                                                    passwordDialog.targetNetwork = modelData
                                                    if (modelData.isSecure && !modelData.saved)
                                                        passwordDialog.visible = true
                                                    else
                                                        Wifi.connect(modelData, "")
                                                }
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 12

                                            Item {
                                                width: 28
                                                height: 28

                                                Text {
                                                    id: netIcon
                                                    anchors.centerIn: parent

                                                    font.pixelSize: 22
                                                    text: {
                                                        if (isConnecting) return "󰑐"
                                                        if (modelData.active) return "󰄬"
                                                        const s = modelData.strength
                                                        if (s >= 75) return "󰤨"
                                                        if (s >= 50) return "󰤥"
                                                        if (s >= 25) return "󰤢"
                                                        return "󰤟"
                                                    }
                                                    color: (isConnecting || modelData.active)
                                                        ? theme.interactiveColor
                                                        : theme.textColor

                                                    RotationAnimator on rotation {
                                                        from: 0; to: 360
                                                        duration: 900
                                                        loops: Animation.Infinite
                                                        running: isConnecting
                                                    }
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                Text {
                                                    text: modelData.name
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                    color: theme.textColor
                                                }

                                                Text {
                                                    visible: isConnecting
                                                    text: "Connecting..."
                                                    font.pixelSize: 11
                                                    color: theme.interactiveColor
                                                }
                                            }

                                            Rectangle {
                                                visible: modelData.saved && !isConnecting
                                                Layout.preferredWidth: 30
                                                Layout.preferredHeight: 30
                                                radius: 6
                                                z: 1
                                                color: forgetMouseArea.containsMouse
                                                    ? theme.red
                                                    : "transparent"

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰺝"

                                                    font.pixelSize: 16
                                                    color: forgetMouseArea.containsMouse
                                                        ? theme.backgroundColor
                                                        : theme.textColor2
                                                }

                                                MouseArea {
                                                    id: forgetMouseArea
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: mouse => {
                                                        mouse.accepted = true
                                                        Wifi.forget(modelData.name)
                                                    }
                                                }
                                            }
                                        }

                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: passwordDialog
                    anchors.fill: parent
                    visible: false

                    color: theme.yellow
                    opacity: 0.85

                    property var targetNetwork: null

                    Rectangle {
                        anchors.centerIn: parent
                        width: 320
                        height: 220
                        radius: 12
                        color: theme.backgroundColor
                        border.color: theme.interactiveColor
                        border.width: 2

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 16

                            Text {
                                text: "Enter Password"
                                font.bold: true
                                font.pixelSize: 16
                                color: theme.textColor
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 40
                                radius: 6
                                color: theme.backgroundColor
                                border.color: passwordInput.activeFocus
                                    ? theme.interactiveColor
                                    : theme.textColor2
                                border.width: passwordInput.activeFocus ? 2 : 1

                                FocusScope {
                                    focus: passwordDialog.visible
                                    id: inputScope
                                    anchors.fill: parent
                                    TextField {
                                        id: passwordInput
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        echoMode: TextInput.Password
                                        color: theme.textColor
                                        selectionColor: theme.interactiveColor
                                        selectedTextColor: theme.backgroundColor
                                        font.pixelSize: 14
                                        placeholderText: "Enter Password"
                                        focus: true
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 38
                                    radius: 8
                                    color: cancelMouseArea.containsMouse
                                        ? theme.backgroundColor
                                        : theme.backgroundColor2
                                    border.color: theme.yellow
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Cancel"
                                        color: theme.textColor
                                    }

                                    MouseArea {
                                        id: cancelMouseArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            passwordDialog.visible = false
                                            passwordInput.text = ""
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 38
                                    radius: 8
                                    color: theme.interactiveColor

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Connect"
                                        color: theme.backgroundColor
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            Wifi.connect(
                                                passwordDialog.targetNetwork,
                                                passwordInput.text
                                            )
                                            passwordDialog.visible = false
                                            passwordInput.text = ""
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    StyledText {
        text: Network.connectionSymbol
    }

}

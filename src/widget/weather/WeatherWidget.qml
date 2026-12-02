import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.element
import qs.i18n
import qs.services.weather
import qs.theme

StyledPopup {
    id: root
    readonly property var theme: Themes.active

    function formatTemperature(value) {
        const temperature = Number(value);
        return (isFinite(temperature) ? Math.round(temperature) : "--") + Weather.unitSymbol;
    }

    contentItem: WrapperRectangle {
        color: theme.backgroundColor2
        radius: theme.borderRadius
        margin: theme.margin + 2

        ColumnLayout {
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    text: Weather.currentEmoji
                    font.family: "Noto Color Emoji"
                    font.pixelSize: 34
                }

                ColumnLayout {
                    spacing: 2

                    StyledText {
                        text: Weather.locationName || I18n.t("ui.unknown")
                        font.pixelSize: 16
                    }

                    StyledText {
                        visible: Weather.status === "ready"
                        color: theme.textColor2
                        font.pixelSize: 12
                        text: [
                            I18n.t("weather.feelsLike", root.formatTemperature(Weather.current.apparentTemperature)),
                            I18n.t("weather.humidity", Math.round(Weather.current.humidity)),
                            I18n.t("weather.wind", Math.round(Weather.current.windSpeed), Weather.speedUnit)
                        ].join("  ·  ")
                    }
                }
            }

            Loader {
                Layout.fillWidth: true
                active: Weather.status === "ready"
                sourceComponent: forecastComponent
            }

            Loader {
                Layout.fillWidth: true
                active: Weather.status !== "ready"
                sourceComponent: statusComponent
            }
        }
    }

    Row {
        spacing: 5

        StyledText {
            text: Weather.currentEmoji
            font.family: "Noto Color Emoji"
            font.pixelSize: 16
        }

        StyledText {
            text: Weather.temperatureText
        }
    }

    Component {
        id: statusComponent

        StyledText {
            color: theme.textColor2
            text: Weather.status === "loading"
                ? I18n.t("weather.loading")
                : I18n.t("weather.unavailable")
        }
    }

    Component {
        id: forecastComponent

        ColumnLayout {
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: theme.opacity(theme.textColor2, 0.2)
            }

            StyledText {
                text: I18n.t("weather.hourly")
                font.pixelSize: 13
            }

            Grid {
                columns: 8
                flow: Grid.TopToBottom
                spacing: 4

                Repeater {
                    model: Weather.hourly

                    Rectangle {
                        width: 50
                        height: 60
                        radius: theme.borderRadius / 2
                        color: modelData.time === Weather.currentHourTime ? theme.interactiveColor : "transparent"

                        ColumnLayout {
                            anchors {
                                fill: parent
                                margins: 2
                            }
                            spacing: 0

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.time === Weather.currentHourTime
                                    ? I18n.t("weather.now") : modelData.label
                                color: modelData.time === Weather.currentHourTime
                                    ? theme.backgroundColor : theme.textColor2
                                font.pixelSize: 10
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.emoji
                                font.family: "Noto Color Emoji"
                                font.pixelSize: 16
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.formatTemperature(modelData.temperature)
                                color: modelData.time === Weather.currentHourTime
                                    ? theme.backgroundColor : theme.textColor
                                font.pixelSize: 12
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                visible: modelData.precipitation > 0
                                text: I18n.t("weather.precipitation", Math.round(modelData.precipitation))
                                color: modelData.time === Weather.currentHourTime
                                    ? theme.backgroundColor : theme.textColor2
                                font.pixelSize: 9
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: theme.opacity(theme.textColor2, 0.2)
            }

            StyledText {
                text: I18n.t("weather.forecast")
                font.pixelSize: 13
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                StyledText {
                    Layout.preferredWidth: 64
                    text: ""
                }

                StyledText {
                    Layout.preferredWidth: 26
                    text: I18n.t("weather.day")
                    color: theme.textColor2
                    font.pixelSize: 10
                }

                StyledText {
                    Layout.preferredWidth: 44
                    text: ""
                }

                StyledText {
                    Layout.preferredWidth: 10
                    text: ""
                }

                StyledText {
                    Layout.preferredWidth: 44
                    text: ""
                }

                StyledText {
                    Layout.preferredWidth: 26
                    text: I18n.t("weather.night")
                    color: theme.textColor2
                    font.pixelSize: 10
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            ColumnLayout {
                spacing: 2

                Repeater {
                    model: Weather.daily

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        StyledText {
                            Layout.preferredWidth: 64
                            text: modelData.date === Weather.todayDate
                                ? I18n.t("weather.today") : modelData.label
                            color: theme.textColor2
                            font.pixelSize: 12
                        }

                        StyledText {
                            Layout.preferredWidth: 26
                            text: modelData.dayEmoji
                            font.family: "Noto Color Emoji"
                            font.pixelSize: 15
                        }

                        StyledText {
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignRight
                            text: root.formatTemperature(modelData.max)
                            font.pixelSize: 12
                        }

                        StyledText {
                            Layout.preferredWidth: 10
                            text: "/"
                            color: theme.textColor2
                            font.pixelSize: 12
                        }

                        StyledText {
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignRight
                            text: root.formatTemperature(modelData.min)
                            color: theme.textColor2
                            font.pixelSize: 12
                        }

                        StyledText {
                            Layout.preferredWidth: 26
                            text: modelData.nightEmoji
                            font.family: "Noto Color Emoji"
                            font.pixelSize: 15
                        }
                    }
                }
            }
        }
    }
}

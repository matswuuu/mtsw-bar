import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls.Material
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.element
import qs.i18n
import qs.utils
import qs.theme
import qs.services.sound

WrapperRectangle {
    readonly property var theme: Themes.active

    id: player
    child: l
    color: theme.backgroundColor2
    radius: theme.borderRadius
    margin: theme.margin + 4

    RowLayout {
        id: l
        spacing: 14

        StyledImage {
            width: 150
            height: 150
            source: MprisUtil.getImage()
            radius: theme.borderRadius
        }

        Item {
            id: rightBlock
            implicitWidth: 300
            implicitHeight: 150

            ColumnLayout {
                spacing: 4

                StyledText {
                    text: MprisUtil.getTitle(64, I18n.t("ui.untitled"))
                    font {
                        pixelSize: 18
                    }
                    width: rightBlock.width
                    Layout.fillWidth: true
                }
                StyledText {
                    text: MprisUtil.getArtist(64, I18n.t("ui.unknown"))
                }
            }

            ColumnLayout {
                spacing: 4
                anchors {
                    bottom: parent.bottom
                    horizontalCenter: parent.horizontalCenter
                    bottomMargin: 10
                }

                StyledText {
                    text: Formatter.formatTime(MprisUtil.getPlayedSeconds()) + "/" + Formatter.formatTime(MprisUtil.getTotalSeconds())
                }

                RowLayout {
                    id: layout
                    spacing: 4

                    MaterialSymbol {
                        id: skipPrevous
                        text: "skip_previous"
                    }

                    StyledProgressBar {
                        id: progressBar
                        value: MprisUtil.getPlayedSeconds() / MprisUtil.getTotalSeconds()
                        implicitWidth: rightBlock.width - (skipPrevous.width + skipNext.width + layout.spacing * 2)
                    }

                    MaterialSymbol {
                        id: skipNext
                        text: "skip_next"
                    }
                }
            }
        }
    }
}

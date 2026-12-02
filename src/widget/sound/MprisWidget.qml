import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.element
import qs.utils
import qs.config
import qs.i18n
import qs.theme
import qs.services.sound

StyledPopup {
    id: root

    readonly property var theme: Themes.active

    readonly property MprisPlayer player: MprisUtil.activePlayer
    readonly property bool hasPlayer: player !== null

    // Current picture
    readonly property string artUrl: MprisUtil.image ?? ""

    // What's playing
    readonly property string title: MprisUtil.title
    readonly property string artist: MprisUtil.artist

    // Time / progress
    property int progressTick: 0
    readonly property bool playing: hasPlayer && player.playbackState === MprisPlaybackState.Playing
    readonly property real totalSeconds: { progressTick; return MprisUtil.getTotalSeconds(); }
    readonly property real playedSeconds: { progressTick; return MprisUtil.getPlayedSeconds(); }
    readonly property real progress: totalSeconds > 0
        ? Math.min(1, Math.max(0, playedSeconds / totalSeconds))
        : 0

    // --- Tooltip content ---
    contentItem: Rectangle {
        implicitWidth: 320
        implicitHeight: 100
        color: root.theme.backgroundColor
        radius: root.theme.borderRadius

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.theme.margin
            spacing: 8

            // Current picture
            Item {
                implicitWidth: 64
                implicitHeight: 64
                Layout.alignment: Qt.AlignVCenter

                StyledImage {
                    anchors.fill: parent
                    visible: root.artUrl !== ""
                    source: root.artUrl
                    radius: root.theme.borderRadius
                }

                Rectangle {
                    anchors.fill: parent
                    visible: root.artUrl === ""
                    radius: root.theme.borderRadius
                    color: root.theme.backgroundColor2

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "music_note"
                        font.pixelSize: 24
                    }
                }
            }

            // What's playing + time + progress
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: root.title || I18n.t("ui.untitled")
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: root.artist !== ""
                    text: root.artist
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                    font.pixelSize: 11
                    opacity: 0.7
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    StyledText {
                        text: Formatter.formatTime(root.playedSeconds)
                        font.pixelSize: 11
                    }

                    StyledProgressBar {
                        Layout.fillWidth: true
                        value: root.progress
                    }

                    StyledText {
                        text: Formatter.formatTime(root.totalSeconds)
                        font.pixelSize: 11
                    }
                }
            }

            // Controls
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                SymbolButton {
                    symbol: "skip_previous"
                    enabled: root.hasPlayer
                    onClicked: if (root.player) root.player.previous()
                }

                SymbolButton {
                    symbol: root.playing ? "pause" : "play_arrow"
                    enabled: root.hasPlayer
                    onClicked: {
                        if (!root.player) return;
                        if (root.playing) root.player.pause();
                        else root.player.play();
                    }
                }

                SymbolButton {
                    symbol: "skip_next"
                    enabled: root.hasPlayer
                    onClicked: if (root.player) root.player.next()
                }
            }
        }
    }

    // --- Widget itself shows only this ---
    StyledText {
        text: `${MprisUtil.shortTitle} - ${MprisUtil.shortArtist}`
    }

    // --- Update time + progress while playing ---
    Timer {
        interval: 1000
        repeat: true
        running: root.playing
        onTriggered: {
            if (root.player) root.player.positionChanged(); // re-read position
            root.progressTick++;
        }
    }
}

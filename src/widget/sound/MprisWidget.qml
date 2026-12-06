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
    visible: MprisUtil.shortTitle !== "?" || MprisUtil.shortArtist !== "?"

    readonly property var theme: Themes.active

    // Marquee title line
    readonly property string trackText: fullName(MprisUtil.title, MprisUtil.artist)
    readonly property string nowPlayingText: fullName(MprisUtil.shortTitle, MprisUtil.shortArtist)
    readonly property int marqueePixelSize: 15
    readonly property var marqueeWrapMode: Text.NoWrap

    // Time labels
    readonly property string playedTimeText: Formatter.formatTime(MprisUtil.getPlayedSeconds())
    readonly property string totalTimeText: Formatter.formatTime(MprisUtil.getTotalSeconds())
    readonly property int timePixelSize: 12
    readonly property color timeColor: theme.textColor
    readonly property MprisPlayer player: MprisUtil.activePlayer
    readonly property bool hasPlayer: player !== null
    readonly property string artUrl: MprisUtil.image ?? ""
    readonly property bool playing: hasPlayer && player.playbackState === MprisPlaybackState.Playing

    function fullName(title, artist): string {
        if (!title) return artist
        if (!artist) return title
        return `${title} • ${artist}`
    }

    contentItem: Item {
        implicitWidth: 340
        implicitHeight: 140

        Loader {
            anchors.fill: parent
            sourceComponent: root.artUrl !== ""
                ? imageBackground
                : rectangleBackground
        }

        Component {
            id: imageBackground

            Item {
                StyledImage {
                    anchors.fill: parent
                    source: root.artUrl
                    radius: theme.borderRadius
                }

                Rectangle {
                    anchors.fill: parent
                    radius: theme.borderRadius - 2.5

                    gradient: Gradient {
                        GradientStop {
                            position: 0.0; color: "#99000000"
                        }
                        GradientStop {
                            position: 0.5; color: "#BB000000"
                        }
                        GradientStop {
                            position: 1.0; color: "#DD000000"
                        }
                    }
                }
            }
        }

        Component {
            id: rectangleBackground

            Rectangle {
                anchors.margins: theme.margin
                color: theme.backgroundColor2
                radius: theme.borderRadius
            }
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: theme.margin
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            implicitWidth: 340
            implicitHeight: 100

            Item {
                id: textViewport

                Layout.fillWidth: true
                Layout.preferredHeight: 22

                clip: true

                // Width of one copy plus the gap; scrolling this far loops seamlessly.
                readonly property real scrollDistance: firstText.implicitWidth + marquee.spacing
                readonly property bool marqueeActive: firstText.implicitWidth > textViewport.width

                function restartMarquee() {
                    if (typeof marqueeAnim === "undefined" || !marqueeAnim) return;
                    if (typeof marquee === "undefined" || !marquee) return;

                    marqueeAnim.stop();
                    marquee.x = 0;

                    if (textViewport.marqueeActive)
                        marqueeAnim.start();
                }

                onWidthChanged: restartMarquee()
                Component.onCompleted: restartMarquee()

                Connections {
                    target: root
                    function onTrackTextChanged() { textViewport.restartMarquee(); }
                }

                Row {
                    id: marquee

                    height: parent.height
                    spacing: 40

                    StyledText {
                        id: firstText

                        text: root.trackText
                        font.pixelSize: root.marqueePixelSize
                        height: parent.height
                        wrapMode: root.marqueeWrapMode

                        onImplicitWidthChanged: textViewport.restartMarquee()
                    }

                    StyledText {
                        text: root.trackText
                        font.pixelSize: root.marqueePixelSize
                        height: parent.height
                        wrapMode: root.marqueeWrapMode

                        // Duplicate copy only needed to make the scroll loop seamless.
                        visible: textViewport.marqueeActive
                    }
                }

                NumberAnimation {
                    id: marqueeAnim

                    target: marquee
                    property: "x"
                    from: 0
                    to: -textViewport.scrollDistance
                    duration: 8000
                    loops: Animation.Infinite
                    easing.type: Easing.Linear
                }
            }

            StyledProgressBar {
                id: progressBar
                value: MprisUtil.getPlayedSeconds() / MprisUtil.getTotalSeconds()
                Layout.fillWidth: true
                Layout.maximumWidth: parent.width
            }

            RowLayout {
                Layout.maximumHeight: 1
                Layout.alignment: Qt.AlignTop

                Text {
                    text: root.playedTimeText
                    color: root.timeColor
                    font.pixelSize: root.timePixelSize
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: root.totalTimeText
                    color: root.timeColor
                    font.pixelSize: root.timePixelSize
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 12

                Item {
                    Layout.fillWidth: true
                }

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

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    StyledText {
        text: root.nowPlayingText
    }
}

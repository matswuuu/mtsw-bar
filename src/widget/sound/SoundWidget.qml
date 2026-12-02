import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.widget
import qs.element
import qs.theme
import qs.utils
import qs.services.sound

WrapperRectangle {
    readonly property var theme: Themes.active
    property string format: "HH:mm ddd dd MMM"

    color: theme.backgroundColor
    radius: theme.borderRadius
    margin: theme.margin

    RowLayout {
        spacing: 8

        StyledPopup {
            visible: MprisUtil.shortTitle !== "?" || MprisUtil.shortArtist !== "?"
            contentItem: PlayerControl {

            }

            MprisWidget {
            }
        }

        // Output (speaker) tooltip: volume, mute, available output devices + switching
        StyledPopup {
            contentItem: AudioDevicePanel {
                isInput: false
            }

            MaterialSymbol {
                text: Sound.getOutputSymbol()
                font.pixelSize: 18
            }
        }

        // Microphone (input) tooltip: volume, mute, available input devices + switching
        StyledPopup {
            contentItem: AudioDevicePanel {
                isInput: true
            }

            MaterialSymbol {
                text: Sound.getInputSymbol()
                font.pixelSize: 18
            }
        }
    }
}

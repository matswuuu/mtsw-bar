import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.element.osd as Osd
import qs.services.brightness
import qs.i18n
import qs.utils

Osd.DisplayIndicator {
    id: brightnessIndicator
    Layout.alignment: Qt.AlignHCenter
    title: I18n.t("ui.brightness")
    icon: Brightness.getSymbol()

    Connections {
        target: Brightness

        function onBrightnessChanged(currentBrightness, maxBrightness) {
            brightnessIndicator.value = maxBrightness > 0
                ? Math.floor(currentBrightness / maxBrightness * 100)
                : 0;
            brightnessIndicator.icon = Brightness.getSymbol();
            brightnessIndicator.show();
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

Singleton
{
    id: root

    property var symbols: ({
        0: "wb_sunny"
    })

    property int maxBrightness
    property int currentBrightness

    signal brightnessChanged(currentBrightness: int, maxBrightness: int)

    function getSymbol(): string {
        return Collection.floorValue(symbols, currentBrightness);
    }

    Process {
        id: maxBrightnessProc
        command: ["brightnessctl", "m"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                const parsedMax = parseInt(data, 10);
                if (Number.isFinite(parsedMax)) {
                    maxBrightness = parsedMax
                }
            }
        }
    }
    Process {
        id: currentBrightnessProc
        command: ["brightnessctl", "g"]
        stdout: SplitParser {
            onRead: data => {
                const currentBrightness = parseInt(data, 10);
                if (!Number.isFinite(currentBrightness)) return;
                if (currentBrightness !== root.currentBrightness) {
                    root.currentBrightness = currentBrightness
                    brightnessChanged(currentBrightness, maxBrightness);
                }
            }
        }
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            currentBrightnessProc.running = true;
        }
    }
}

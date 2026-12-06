pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton
{
    property int maxHistory: 60

    property color tempColor
    property int thermalZone
    property bool hasTempSource: false
    property bool useHwmon: false
    property string hwmonPath
    // Usage
    property int maxUsage: 100
    property int cpuUsage: 0
    // Frequency
    property int minFreq: 1
    property int maxFreq: 1
    property int cpuFreq: 1
    // Temperature
    property int maxTemp: 100
    property int cpuTemp: 1

    property list < int > usageHistory
    :
    []
    property list < int > tempHistory
    :
    []
    property list < int > freqHistory
    :
    []
    property int prevIdle: 0
    property int prevTotal: 0

    function pushToHistory(array, value) {
        array.push(value)

        // Keep bounded history; otherwise every 1 Hz update does more
        // JavaScript/Canvas work than the previous second.
        while (maxHistory > 0 && array.length > maxHistory) {
            array.shift()
        }
    }

    function updateUsage() {
        fileStat.reload()
        const lines = fileStat.text().split("\n")
        const cpuLine = lines[0] || ""
        const parts = cpuLine.trim().split(/\s+/)
        if (parts[0] !== "cpu") return

        const values = parts.slice(1).map(Number)
        const idle = values[3] + (values[4] || 0)
        const total = values.reduce((a, b) => a + b, 0)

        const deltaIdle = idle - prevIdle
        const deltaTotal = total - prevTotal

        if (deltaTotal > 0) {
            cpuUsage = ((deltaTotal - deltaIdle) / deltaTotal) * 100
        }

        prevIdle = idle
        prevTotal = total

        pushToHistory(usageHistory, cpuUsage)
    }

    function updateTemp() {
        if (!hasTempSource) return

        if (useHwmon) {
            fileHwmonTemp.reload()
            const tempRaw = Number(fileHwmonTemp.text()) || 0
            cpuTemp = Math.floor(tempRaw / 1000)
        } else {
            fileTemp.reload()
            const tempRaw = Number(fileTemp.text()) || 0
            cpuTemp = Math.floor(tempRaw / 1000)
        }

        const percent = cpuTemp / maxTemp
        tempColor = Qt.rgba(
            (128 + 127 * percent) / 255,
            (128 + 127 * (1 - percent)) / 255,
            0,
            1
        )

        pushToHistory(tempHistory, cpuTemp)
    }

    function getFreq(file: FileView): int {
        file.reload();
        const freqRaw = Number(file.text()) || 0;
        return Math.floor(freqRaw / 1000);
    }

    function updateFreq() {
        minFreq = getFreq(fileMinFreq);
        maxFreq = getFreq(fileMaxFreq);
        cpuFreq = getFreq(fileCurFreq);
        pushToHistory(freqHistory, cpuFreq);
    }

    Process {
        id: findZoneProcess
        command: ["bash", "-c", "for z in /sys/class/thermal/thermal_zone*; do echo $(basename $z):$(cat $z/type); done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const types = ["cpu", "pkg", "core", "k10temp", "amd"]
                const lines = this.text.trim().split("\n")
                for (let line of lines) {
                    let parts = line.split(":")
                    if (parts.length < 2) continue
                    const zoneName = parts[0]
                    const type = parts[1].toLowerCase()
                    const match = types.some(k => type.includes(k))

                    if (match) {
                        thermalZone = parseInt(zoneName.replace("thermal_zone", ""))
                        hasTempSource = true
                        return
                    }
                }
                findHwmonProcess.running = true
            }
        }
    }

    Process {
        id: findHwmonProcess
        command: ["bash", "-c", "for d in /sys/class/hwmon/hwmon*; do if [ -f \"$d/name\" ]; then name=$(cat \"$d/name\"); if echo \"$name\" | grep -qi 'k10temp'; then echo \"$d\"; break; fi; fi; done"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim()
                if (path.length > 0) {
                    hwmonPath = path
                    useHwmon = true
                    hasTempSource = true
                }
            }
        }
    }

    FileView {
        id: fileStat
        path: "/proc/stat"
    }

    FileView {
        id: fileTemp
        path: "/sys/class/thermal/thermal_zone" + thermalZone + "/temp"
    }

    FileView {
        id: fileHwmonTemp
        path: hwmonPath.length > 0 ? hwmonPath + "/temp1_input" : ""
    }

    // Frequency
    FileView {
        id: fileMinFreq;
        path: "/sys/devices/system/cpu/cpu0/cpufreq/scaling_min_freq"
    }
    FileView {
        id: fileMaxFreq;
        path: "/sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq"
    }
    FileView {
        id: fileCurFreq;
        path: "/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq"
    }

    Timer {
        id: timer
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            updateUsage();
            updateTemp();
            updateFreq();
        }
    }
}

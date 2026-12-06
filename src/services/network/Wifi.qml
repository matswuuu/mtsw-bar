pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool scanning: false
    property bool connecting: false
    property string lastErrorMessage: ""
    property string message: ""
    property var active: null
    property var connections: []
    property string lastNetworkAttempt: ""
    property var savedNames: []

    function _success() {
        lastErrorMessage = ""
        message = "ok"
    }

    function _fail(text) {
        lastErrorMessage = text
        message = "error"
    }

    function _parseNetwork(line) {
        const parts = line.split(":")
        if (parts.length < 3) return

        const inUse = parts[0] === "*"
        const strength = parseInt(parts[parts.length - 2]) || 0
        const security = parts[parts.length - 1] || ""
        const name = parts.slice(1, parts.length - 2).join(":")
        if (name === "") return

        root.connections = root.connections.concat([{
            name: name,
            type: "wifi",
            active: inUse,
            strength: strength,
            isSecure: security !== "" && security !== "--",
            saved: root.savedNames.includes(name)
        }])

        if (inUse) root.active = { name: name }
    }

    function rescan() {
        if (root.scanning) return
        root.scanning = true
        root.connections = []
        root.active = null
        savedProcess.running = true
    }

    function toggleWifi() {
        toggleProcess.running = true
    }

    function connect(network, password) {
        if (!network || !network.name) return

        connectProcess.targetName = network.name
        const args = ["nmcli", "device", "wifi", "connect", network.name]
        if (password) args.push("password", password)
        connectProcess.command = args
        connectProcess.running = true
    }

    function disconnect() {
        disconnectProcess.running = true
    }

    function forget(name) {
        if (!name) return
        const saved = root.savedNames.filter(n => n === name || n.startsWith(name + "_"))
        forgetProcess.targetName = name
        forgetProcess.command = ["nmcli", "connection", "delete", saved.length > 0 ? saved[0] : name]
        forgetProcess.running = true
    }

    Process {
        id: savedProcess
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show | awk -F: '$2 == \"802-11-wireless\" {print $1}'"]
        stdout: SplitParser {
            onRead: data => {
                const name = data.trim()
                if (name !== "") root.savedNames = root.savedNames.concat([name])
            }
        }
        onStarted: {
            root.savedNames = []
            root.scanning = true
        }
        onExited: scanProcess.running = true
    }

    Process {
        id: scanProcess
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list"]
        stdout: SplitParser {
            onRead: data => root._parseNetwork(data)
        }
        stderr: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "") root._fail(text)
            }
        }
        onExited: root.scanning = false
    }

    Process {
        id: toggleProcess
        command: ["sh", "-c", "[ \"$(nmcli radio wifi)\" = \"enabled\" ] && nmcli radio wifi off || nmcli radio wifi on"]
        stderr: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "") root._fail(text)
            }
        }
        onExited: root.rescan()
    }

    Process {
        id: connectProcess
        property string targetName: ""
        command: []
        stderr: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "") root._fail(text)
            }
        }
        onStarted: {
            root.connecting = true
            root.lastNetworkAttempt = targetName
            root._success()
        }
        onExited: {
            root.connecting = false
            root.rescan()
        }
    }

    Process {
        id: disconnectProcess
        command: ["sh", "-c", "dev=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2 == \"wifi\" {print $1; exit}'); [ -n \"$dev\" ] && nmcli device disconnect \"$dev\""]
        stderr: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "") root._fail(text)
            }
        }
        onExited: root.rescan()
    }

    Process {
        id: forgetProcess
        property string targetName: ""
        command: []
        stderr: StdioCollector {
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "") root._fail(text)
            }
        }
        onExited: root.rescan()
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.rescan()
    }

    Component.onCompleted: root.rescan()
}

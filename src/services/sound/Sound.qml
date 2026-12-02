pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.utils

Singleton
{
    id: root

    property string outputMutedSymbol: "volume_off"
    property var outputSymbols: ({
        0: "volume_off",
        1: "volume_mute",
        25: "volume_down",
        50: "volume_up"
    })
    property string inputMutedSymbol: "mic_off"
    property var inputSymbols: ({
        0: "mic_off",
        1: "mic"
    })

    // --- Pipewire (Quickshell built-in sound control) ---
    // Quickshell ships Quickshell.Services.Pipewire, a native PipeWire
    // binding, so no external `wpctl` calls are needed. All audio state
    // (volume, mute, available devices, default device) comes from Pipewire,
    // and changes are applied directly to PipeWire nodes.

    readonly property bool ready: Pipewire.ready

    // Currently active devices
    readonly property var outputNode: Pipewire.defaultAudioSink
    readonly property var inputNode: Pipewire.defaultAudioSource

    // Available devices (non-stream audio sinks / sources)
    readonly property var outputDevices: filterDevices(true)
    readonly property var inputDevices: filterDevices(false)

    // Volume: integer percent (0-100+), muted flags
    readonly property bool outputMuted: outputNode?.audio?.muted ?? false
    readonly property int outputVolume: Math.round((outputNode?.audio?.volume ?? 0) * 100)
    readonly property bool inputMuted: inputNode?.audio?.muted ?? false
    readonly property int inputVolume: Math.round((inputNode?.audio?.volume ?? 0) * 100)

    signal outputUpdated(volume: int, muted: bool)

    onOutputVolumeChanged: outputUpdated(outputVolume, outputMuted)
    onOutputMutedChanged: outputUpdated(outputVolume, outputMuted)

    function filterDevices(isSink) {
        const nodes = Pipewire.nodes.values;
        const result = [];
        for (let i = 0; i < nodes.length; i++) {
            const node = nodes[i];
            if (node.isStream) continue;
            if (!(node.type & PwNodeType.Audio)) continue;
            if (node.isSink !== isSink) continue;
            if (!node.ready) continue;
            result.push(node);
        }
        result.sort((a, b) => deviceName(a).localeCompare(deviceName(b)));
        return result;
    }

    function deviceName(node) {
        return node?.description || node?.nickname || node?.name || "";
    }

    // PipeWire tracks nodes only while a PwObjectTracker references them;
    // bind every node so `audio` (volume/mute/channels) is populated.
    PwObjectTracker {
        objects: Pipewire.nodes.values
    }

    function getOutputSymbol() {
        if (outputMuted) return outputMutedSymbol;
        return Collection.floorValue(outputSymbols, outputVolume);
    }

    function getInputSymbol() {
        if (inputMuted) return inputMutedSymbol;
        return Collection.floorValue(inputSymbols, inputVolume);
    }

    // --- Controls ---

    function clampPercent(volume) {
        return Math.max(0, Math.min(100, volume));
    }

    // Set volume in percent (0-100) for a node, defaulting to the active device.
    function setVolume(node, volume) {
        if (!node?.audio) return;
        node.audio.volume = clampPercent(volume) / 100;
    }

    function setOutputVolume(volume) {
        setVolume(outputNode, volume);
    }

    function setInputVolume(volume) {
        setVolume(inputNode, volume);
    }

    function setMuted(node, muted) {
        if (!node?.audio) return;
        node.audio.muted = muted;
    }

    function setOutputMuted(muted) {
        setMuted(outputNode, muted);
    }

    function setInputMuted(muted) {
        setMuted(inputNode, muted);
    }

    function toggleOutputMuted() {
        setOutputMuted(!outputMuted);
    }

    function toggleInputMuted() {
        setInputMuted(!inputMuted);
    }

    // Switch the default output/input device.
    function setOutputDevice(node) {
        if (!node) return;
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setInputDevice(node) {
        if (!node) return;
        Pipewire.preferredDefaultAudioSource = node;
    }
}

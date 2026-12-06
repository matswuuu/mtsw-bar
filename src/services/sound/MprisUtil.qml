pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick
import qs.config

Singleton {
    readonly property list<var> players: Mpris.players.values
    // Prefer a player that actually has art; fall back to players[0].
    readonly property MprisPlayer activePlayer:
        players.find(p => p.trackArtUrl) ?? (players.length >= 1 ? players[0] : null)
    readonly property string title: {
        const raw = activePlayer ? (activePlayer.trackTitle ?? "") : "";
        return cleanUpTitle ? cleanTitle(raw) : raw;
    }
    readonly property string artist: activePlayer ? activePlayer.trackArtist?.toString() ?? "" : ""
    readonly property bool cleanUpTitle: Config.config.bar.sound.cleanUpTitle ?? false
    readonly property string image: activePlayer ? activePlayer.trackArtUrl : null

    readonly property string shortTitle: substringOr(title, Config.config.bar.sound.titleLength, "?")
    readonly property string shortArtist: substringOr(artist, Config.config.bar.sound.artistLength, "?")

    function substringOr(s: string, length: int, ifNull: string): string {
        return s ? s.substring(0, length + 1) || ifNull : ifNull
    }

    function getImage(): string {
        return image ?? "";
    }

    function getTitle(length: int, ifNull: string): string {
        return substringOr(title, length, ifNull);
    }

    function getArtist(length: int, ifNull: string): string {
        return substringOr(artist, length, ifNull);
    }

    // Clean up title: drop trailing source, e.g. "Девочка | YouTube Music" -> "Девочка"
    function cleanTitle(s: string): string {
        const trimmed = (s ?? "").trim();
        if (!trimmed) return "";
        return trimmed.split(/\s*\|\s*/)[0].trim();
    }

    function getPlayedSeconds() {
        if (!activePlayer) return 0;

        const pos = activePlayer.position;
        const total = getTotalSeconds();
        return pos > total ? pos - total : pos;
    }

    function getTotalSeconds() {
        return activePlayer ? activePlayer.length : 0;
    }

    Timer {
        running: activePlayer && activePlayer.playbackState === MprisPlaybackState.Playing
        interval: 1000
        repeat: true
        onTriggered: activePlayer.positionChanged()
    }
}
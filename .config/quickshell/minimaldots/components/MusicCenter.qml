import QtQuick
import Quickshell.Services.Mpris

QtObject {
    id: root

    // Prefer a player currently Playing; otherwise fall back to the first player with metadata
    readonly property var player: {
        const players = Mpris.players.values;
        if (!players || players.length === 0) return null;

        let fallback = null;
        for (let i = 0; i < players.length; i++) {
            const p = players[i];
            if (!p) continue;
            if (p.playbackState === MprisPlaybackState.Playing) {
                return p;
            }
            if (!fallback && p.trackTitle && p.trackTitle.trim() !== "") {
                fallback = p;
            }
        }
        return fallback;
    }

    readonly property bool isPlaying: root.player ? root.player.playbackState === MprisPlaybackState.Playing : false
    readonly property bool active: root.player !== null && root.title !== ""
    readonly property string title: root.player && root.player.trackTitle ? root.player.trackTitle.trim() : ""
    readonly property string artist: root.player && root.player.trackArtist ? root.player.trackArtist.trim() : ""
    readonly property string coverUrl: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""

    readonly property bool canGoPrevious: root.player ? root.player.canGoPrevious : false
    readonly property bool canGoNext: root.player ? root.player.canGoNext : false
    readonly property bool canTogglePlaying: root.player ? (root.player.canTogglePlaying || root.player.canPlay || root.player.canPause) : false

    readonly property real position: root.player && root.player.positionSupported ? root.player.position : 0
    readonly property real length: root.player && root.player.lengthSupported ? root.player.length : 0

    function formatTime(seconds) {
        if (!isFinite(seconds) || seconds < 0) return "0:00";
        const total = Math.floor(seconds);
        const mins = Math.floor(total / 60);
        const secs = total % 60;
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    readonly property string timeText: {
        if (!root.active) return "";
        if (root.length > 0) {
            return formatTime(root.position) + "/" + formatTime(root.length);
        }
        if (root.position > 0) {
            return formatTime(root.position);
        }
        return "";
    }

    readonly property string shortTimeText: {
        if (!root.active) return "";
        return formatTime(root.position);
    }

    function previous() {
        if (root.player && root.player.canGoPrevious) {
            root.player.previous();
        }
    }

    function togglePlaying() {
        if (!root.player) return;
        if (root.player.canTogglePlaying) {
            root.player.togglePlaying();
        } else if (root.isPlaying && root.player.canPause) {
            root.player.pause();
        } else if (!root.isPlaying && root.player.canPlay) {
            root.player.play();
        }
    }

    function next() {
        if (root.player && root.player.canGoNext) {
            root.player.next();
        }
    }

    // Update playback position every second only while playing (lightweight on CPU)
    property Timer _posTimer: Timer {
        interval: 1000
        running: root.isPlaying && root.player !== null && root.player.positionSupported
        repeat: true
        onTriggered: {
            if (root.player) {
                root.player.positionChanged();
            }
        }
    }
}

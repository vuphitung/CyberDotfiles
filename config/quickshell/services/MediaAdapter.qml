import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Zero-polling native MPRIS adapter over Quickshell.Services.Mpris.
QtObject {
    id: root

    property int selectedIndex: 0

    readonly property var players: Mpris.players ? Mpris.players.values : []
    readonly property int playerCount: players.length
    readonly property var activePlayer: {
        if (playerCount === 0) return null;
        if (selectedIndex >= 0 && selectedIndex < playerCount) return players[selectedIndex];
        return players[0];
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false
    readonly property string trackTitle: (activePlayer && activePlayer.trackTitle) ? activePlayer.trackTitle : "Không có nhạc đang phát"
    readonly property string trackArtist: (activePlayer && activePlayer.trackArtist) ? activePlayer.trackArtist : "MPRIS sẵn sàng"
    readonly property string trackAlbum: (activePlayer && activePlayer.trackAlbum) ? activePlayer.trackAlbum : ""
    readonly property string trackArtUrl: (activePlayer && activePlayer.trackArtUrl) ? activePlayer.trackArtUrl : ""
    readonly property string playerName: (activePlayer && activePlayer.identity) ? activePlayer.identity : "Media"
    readonly property real position: activePlayer ? Math.max(0, activePlayer.position) : 0
    readonly property real length: (activePlayer && activePlayer.length > 0) ? activePlayer.length : 1

    function togglePlay() {
        if (activePlayer) activePlayer.togglePlaying();
    }

    function next() {
        if (activePlayer) activePlayer.next();
    }

    function previous() {
        if (activePlayer) activePlayer.previous();
    }

    function selectPlayer(idx) {
        if (idx >= 0 && idx < playerCount) selectedIndex = idx;
    }

    function formatTime(sec) {
        var s = Math.max(0, Math.floor(sec || 0));
        var m = Math.floor(s / 60);
        var rem = s % 60;
        return m + ":" + (rem < 10 ? "0" + rem : rem);
    }
}

import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Scope {
    id: root
    // 优先选正在播放的播放器，否则取第一个
    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) || players[0] || null
    readonly property bool hasPlayer: player !== null
    readonly property bool playing: hasPlayer && player.isPlaying
    readonly property string title: hasPlayer && player.trackTitle ? player.trackTitle : "暂无播放"
    readonly property string artist: hasPlayer ? (player.trackArtist || player.identity || "") : "桌面待机"
    readonly property string artUrl: hasPlayer ? (player.trackArtUrl || "") : ""
    readonly property real length: hasPlayer && player.lengthSupported ? player.length : 0
    readonly property real position: hasPlayer && player.positionSupported ? player.position : 0

    function previous() { if (hasPlayer && player.canGoPrevious) player.previous() }
    function togglePlaying() { if (hasPlayer && player.canTogglePlaying) player.togglePlaying() }
    function next() { if (hasPlayer && player.canGoNext) player.next() }

    // MPRIS 不会主动推送播放进度，播放时每秒让 Quickshell 重新读一次
    Timer {
        interval: 1000; repeat: true; running: root.playing
        onTriggered: root.player.positionChanged()
    }
}

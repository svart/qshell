// The media player to show: the one playing, else the first paused one
// with a track (MPRIS; playerctld and the players themselves).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    // var: the linter does not know ObjectModel's `values`.
    readonly property var model: Mpris.players
    readonly property var players: model.values.filter(p => !p.dbusName.endsWith("playerctld"))
    readonly property var player: players.find(p => p.isPlaying) ?? players.find(p => p.playbackState === MprisPlaybackState.Paused && p.trackTitle !== "") ?? null
}

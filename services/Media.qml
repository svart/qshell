// The media player to show: the one playing, else the first paused one
// with a track (MPRIS; playerctld and the players themselves). `artUrl`:
// its track art, kept while the player re-sends the same track without it.
// Media keys and headphone buttons (niri binds) control this player:
//   qs -c qshell ipc call media playPause
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../lib/media.js" as MediaLib

Singleton {
    id: root

    // var: the linter does not know ObjectModel's `values`.
    readonly property var model: Mpris.players
    readonly property var players: model.values.filter(p => !p.dbusName.endsWith("playerctld"))
    readonly property var player: players.find(p => p.isPlaying) ?? players.find(p => p.playbackState === MprisPlaybackState.Paused && p.trackTitle !== "") ?? null

    readonly property string artUrl: MediaLib.artUrl(liveArtUrl, trackKey, keptKey, keptArtUrl)

    readonly property string trackKey: player ? MediaLib.trackKey(player.dbusName, player.trackTitle, player.trackArtist, player.trackAlbum) : ""
    readonly property string liveArtUrl: player?.trackArtUrl ?? ""
    // The URL stays the same, so the Image keeps the picture it loaded,
    // even if the file behind it is gone. Firefox bug FF-1:
    // docs/reference/third-party-bugs.md.
    property string keptKey: ""
    property string keptArtUrl: ""

    // Later: one metadata update changes title and art one signal at a time.
    onTrackKeyChanged: Qt.callLater(keepArt)
    onLiveArtUrlChanged: Qt.callLater(keepArt)

    function keepArt() {
        if (liveArtUrl === "")
            return;
        keptKey = trackKey;
        keptArtUrl = liveArtUrl;
    }

    // Each returns false when there is no player or it cannot do this.
    IpcHandler {
        target: "media"

        function playPause(): bool {
            const p = root.player;
            if (!p?.canTogglePlaying)
                return false;
            p.togglePlaying();
            return true;
        }

        function next(): bool {
            const p = root.player;
            if (!p?.canGoNext)
                return false;
            p.next();
            return true;
        }

        function previous(): bool {
            const p = root.player;
            if (!p?.canGoPrevious)
                return false;
            p.previous();
            return true;
        }
    }
}

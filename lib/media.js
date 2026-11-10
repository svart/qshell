// Now playing: which track art to show.
.pragma library

// One string per track of one player; "" without a title.
function trackKey(dbusName, title, artist, album) {
    return title ? [dbusName, title, artist, album].join("\n") : "";
}

// The player's own art, else the art kept for the same track. Firefox
// drops mpris:artUrl when a site sends the same track again (Yandex Music
// on play after pause) and never sends it back.
function artUrl(liveArt, key, keptKey, keptArt) {
    if (liveArt)
        return liveArt;
    return key !== "" && key === keptKey ? keptArt : "";
}

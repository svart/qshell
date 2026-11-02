// Window-to-screen helpers.
.pragma library

// True if a window with these outputs belongs on screen. A window that is
// on no output yet (the compositor has not said) is shown everywhere.
// screens may be a QML list, so only index access and length are used.
function onScreen(screens, screen) {
    if (screens.length === 0)
        return true;
    for (let i = 0; i < screens.length; i++) {
        if (screens[i] === screen)
            return true;
    }
    return false;
}

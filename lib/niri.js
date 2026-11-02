// niri IPC event stream: state updates as pure functions.
// Events are one JSON object per line on $NIRI_SOCKET after sending
// "EventStream"; see `niri msg --json event-stream`.
.pragma library

function initialState() {
    return { layouts: [], layoutIdx: 0 };
}

// New state after one parsed event; unknown events return state unchanged.
function reduce(state, event) {
    if (event.KeyboardLayoutsChanged) {
        const kl = event.KeyboardLayoutsChanged.keyboard_layouts;
        return Object.assign({}, state, { layouts: kl.names, layoutIdx: kl.current_idx });
    }
    if (event.KeyboardLayoutSwitched)
        return Object.assign({}, state, { layoutIdx: event.KeyboardLayoutSwitched.idx });
    return state;
}

function currentLayout(state) {
    return state.layouts[state.layoutIdx] || "";
}

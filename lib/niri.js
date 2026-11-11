// niri IPC event stream: state updates as pure functions.
// Events are one JSON object per line on $NIRI_SOCKET after sending
// "EventStream"; see `niri msg --json event-stream` (niri 26.04).
.pragma library

function initialState() {
    return { layouts: [], layoutIdx: 0, workspaces: {}, windows: {} };
}

function byId(list) {
    const out = {};
    for (const item of list)
        out[item.id] = item;
    return out;
}

function mapValues(obj, fn) {
    const out = {};
    for (const key in obj)
        out[key] = fn(obj[key]);
    return out;
}

function with_(state, changes) {
    return Object.assign({}, state, changes);
}

// New state after one parsed event; unknown events return state unchanged.
function reduce(state, event) {
    if (event.KeyboardLayoutsChanged) {
        const kl = event.KeyboardLayoutsChanged.keyboard_layouts;
        return with_(state, { layouts: kl.names, layoutIdx: kl.current_idx });
    }
    if (event.KeyboardLayoutSwitched)
        return with_(state, { layoutIdx: event.KeyboardLayoutSwitched.idx });

    if (event.WorkspacesChanged)
        return with_(state, { workspaces: byId(event.WorkspacesChanged.workspaces) });
    if (event.WorkspaceActivated) {
        const { id, focused } = event.WorkspaceActivated;
        const target = state.workspaces[id];
        if (!target)
            return state;
        return with_(state, {
            workspaces: mapValues(state.workspaces, ws => {
                const changes = {};
                if (ws.output === target.output)
                    changes.is_active = ws.id === id;
                if (focused)
                    changes.is_focused = ws.id === id;
                return Object.assign({}, ws, changes);
            })
        });
    }
    if (event.WorkspaceActiveWindowChanged) {
        const { workspace_id, active_window_id } = event.WorkspaceActiveWindowChanged;
        const ws = state.workspaces[workspace_id];
        if (!ws)
            return state;
        return with_(state, { workspaces: Object.assign({}, state.workspaces, { [workspace_id]: Object.assign({}, ws, { active_window_id }) }) });
    }
    if (event.WorkspaceUrgencyChanged) {
        const { id, urgent } = event.WorkspaceUrgencyChanged;
        const ws = state.workspaces[id];
        if (!ws)
            return state;
        return with_(state, { workspaces: Object.assign({}, state.workspaces, { [id]: Object.assign({}, ws, { is_urgent: urgent }) }) });
    }

    if (event.WindowsChanged)
        return with_(state, { windows: byId(event.WindowsChanged.windows) });
    if (event.WindowOpenedOrChanged) {
        const win = event.WindowOpenedOrChanged.window;
        const windows = win.is_focused ? mapValues(state.windows, w => Object.assign({}, w, { is_focused: false })) : Object.assign({}, state.windows);
        windows[win.id] = win;
        return with_(state, { windows });
    }
    if (event.WindowClosed) {
        const windows = Object.assign({}, state.windows);
        delete windows[event.WindowClosed.id];
        return with_(state, { windows });
    }
    if (event.WindowFocusChanged) {
        const id = event.WindowFocusChanged.id;
        return with_(state, { windows: mapValues(state.windows, w => Object.assign({}, w, { is_focused: w.id === id })) });
    }
    if (event.WindowUrgencyChanged) {
        const { id, urgent } = event.WindowUrgencyChanged;
        const w = state.windows[id];
        if (!w)
            return state;
        return with_(state, { windows: Object.assign({}, state.windows, { [id]: Object.assign({}, w, { is_urgent: urgent }) }) });
    }
    if (event.WindowFocusTimestampChanged) {
        const { id, focus_timestamp } = event.WindowFocusTimestampChanged;
        const w = state.windows[id];
        if (!w)
            return state;
        return with_(state, { windows: Object.assign({}, state.windows, { [id]: Object.assign({}, w, { focus_timestamp }) }) });
    }
    if (event.WindowLayoutsChanged) {
        const windows = Object.assign({}, state.windows);
        for (const [id, layout] of event.WindowLayoutsChanged.changes) {
            if (windows[id])
                windows[id] = Object.assign({}, windows[id], { layout });
        }
        return with_(state, { windows });
    }
    return state;
}

// Output name of the focused workspace ("eDP-1"); "" before the first event.
function focusedOutput(state) {
    const ws = Object.values(state.workspaces).find(w => w.is_focused);
    return ws ? ws.output ?? "" : "";
}

function currentLayout(state) {
    return state.layouts[state.layoutIdx] || "";
}

// Scrolling-layout order: column, then tile; floating windows last (by id).
function compareWindows(a, b) {
    if (a.is_floating !== b.is_floating)
        return a.is_floating ? 1 : -1;
    const pa = a.layout?.pos_in_scrolling_layout;
    const pb = b.layout?.pos_in_scrolling_layout;
    if (pa && pb && (pa[0] !== pb[0] || pa[1] !== pb[1]))
        return pa[0] - pb[0] || pa[1] - pb[1];
    return a.id - b.id;
}

// Workspaces of `output` that have windows, in niri order, each with its
// windows: [{ id, active, focused, urgent, windows: [{ id, appId, title,
// focused, urgent }] }]. output "" = every output.
function groups(state, output) {
    const result = [];
    const workspaces = Object.values(state.workspaces).filter(ws => output === "" || ws.output === output).sort((a, b) => a.idx - b.idx);
    for (const ws of workspaces) {
        const wins = Object.values(state.windows).filter(w => w.workspace_id === ws.id).sort(compareWindows);
        if (wins.length === 0)
            continue;
        result.push({
            id: ws.id,
            active: ws.is_active,
            focused: ws.is_focused,
            urgent: ws.is_urgent === true || wins.some(w => w.is_urgent),
            windows: wins.map(w => ({ id: w.id, appId: w.app_id ?? "", title: w.title ?? "", focused: w.is_focused, urgent: w.is_urgent === true }))
        });
    }
    return result;
}

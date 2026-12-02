// Launcher search: matching, ranking, usage history, highlighting. Works on
// plain items from any provider (services/Launcher*.qml); knows no QML.
// Item: { key, title, subtitle, icon, terms: [lower-case strings], kind,
// group }. Provider: { id, items }. The launcher's tabs rank one set of
// kinds each (services/Launcher.qml).
.pragma library

// Match quality per tier; usage adds at most USAGE_CAP, so it reorders
// within a tier and can lift an item past the next tier down, never past
// an exact title.
const EXACT = 1000;
const PREFIX = 800;
const WORD = 600;
const INITIALS = 500;
const SUBSTRING = 400;
const FUZZY_MAX = 300;
const FUZZY_MIN = 100;
// A match in a search term (keyword, generic name) counts this much of a
// title match.
const TERM_WEIGHT = 0.6;
const USAGE_CAP = 150;
const USAGE_SCALE = 40;
const HALF_LIFE = 14 * 24 * 3600 * 1000;
const DEFAULT_LIMIT = 100;

// Word starts: index 0, after a separator, and lower→upper case changes.
function wordStarts(text) {
    const starts = [];
    for (let i = 0; i < text.length; i++) {
        const c = text[i];
        if (/[\s\-_.\/:]/.test(c))
            continue;
        const prev = i > 0 ? text[i - 1] : "";
        if (i === 0 || /[\s\-_.\/:]/.test(prev) || (prev !== prev.toUpperCase() && c !== c.toLowerCase()))
            starts.push(i);
    }
    return starts;
}

function range(from, n) {
    const out = [];
    for (let i = 0; i < n; i++)
        out.push(from + i);
    return out;
}

// Substrings and in-order letters need this many letters: shorter ones
// match almost anything.
const LOOSE_MIN = 3;

// One query word against one text: { score, positions } or null. Positions
// index `text` (for bold letters). `strict` (search terms) allows only the
// whole text, its start and word starts.
function matchText(word, text, strict) {
    const q = word.toLowerCase();
    const t = text.toLowerCase();
    if (q === "" || t === "")
        return null;
    if (t === q)
        return { score: EXACT, positions: range(0, q.length) };
    if (t.startsWith(q))
        return { score: PREFIX, positions: range(0, q.length) };

    const starts = wordStarts(text);
    for (const s of starts) {
        if (t.startsWith(q, s))
            return { score: WORD, positions: range(s, q.length) };
    }
    if (strict)
        return null;

    // Initials: every query letter at a word start, in order.
    const initials = [];
    for (const s of starts) {
        if (initials.length < q.length && t[s] === q[initials.length])
            initials.push(s);
    }
    if (q.length > 1 && initials.length === q.length)
        return { score: INITIALS, positions: initials };

    if (q.length < LOOSE_MIN)
        return null;
    const at = t.indexOf(q);
    if (at >= 0)
        return { score: SUBSTRING, positions: range(at, q.length) };

    // Letters in order from a word start, leftmost; a tighter spread
    // scores higher.
    const first = starts.find(s => t[s] === q[0]);
    if (first === undefined)
        return null;
    const positions = [first];
    let from = first + 1;
    for (const c of q.slice(1)) {
        const i = t.indexOf(c, from);
        if (i < 0)
            return null;
        positions.push(i);
        from = i + 1;
    }
    const gaps = positions[positions.length - 1] - positions[0] + 1 - q.length;
    const score = Math.max(FUZZY_MIN, FUZZY_MAX - 10 * gaps - 2 * positions[0]);
    return { score: score, positions: positions, scattered: true };
}

// Query words → { score, positions, scattered } or null. Every word must
// match the title or a term; the score is the mean of each word's best
// match; `scattered` when some word matched only as letters in order.
function scoreItem(words, item) {
    let total = 0;
    const positions = [];
    let scattered = false;
    for (const w of words) {
        let best = matchText(w, item.title);
        let fromTitle = best !== null;
        for (const term of item.terms || []) {
            const m = matchText(w, term, true);
            if (m && (!best || m.score * TERM_WEIGHT > best.score)) {
                best = { score: m.score * TERM_WEIGHT };
                fromTitle = false;
            }
        }
        if (!best)
            return null;
        total += best.score;
        scattered = scattered || best.scattered === true;
        if (fromTitle)
            positions.push(...best.positions);
    }
    return {
        score: total / words.length,
        positions: Array.from(new Set(positions)).sort((a, b) => a - b),
        scattered: scattered
    };
}

function scoreFile(query, title) {
    const name = title.toLowerCase();
    const at = name.indexOf(query);
    if (at < 0)
        return null;
    const score = name === query ? EXACT : at === 0 ? PREFIX : SUBSTRING;
    return { score: score, positions: range(at, query.length) };
}

// Keys of the Russian ЙЦУКЕН layout → the English letters on the same keys,
// for a query typed with the wrong layout on.
const RU = "йцукенгшщзхъфывапролджэячсмитьбюё";
const EN = "qwertyuiop[]asdfghjkl;'zxcvbnm,.`";

function swapLayout(text) {
    let out = "";
    for (const c of text.toLowerCase()) {
        const i = RU.indexOf(c);
        out += i >= 0 ? EN[i] : c;
    }
    return out;
}

function frecency(record, now) {
    if (!record)
        return 0;
    return record.s * Math.pow(0.5, (now - record.t) / HALF_LIFE);
}

// A copy of `usage` with one more use of `key` at `now`.
function recordUse(usage, key, now) {
    const out = Object.assign({}, usage);
    out[key] = { s: frecency(usage[key], now) + 1, t: now };
    return out;
}

function usageBoost(usage, key, now) {
    const f = frecency(usage[key], now);
    return f > 0 ? Math.min(USAGE_CAP, USAGE_SCALE * Math.log2(1 + f)) : 0;
}

// The `cap` highest entries at `now`, as the state file's text.
// Result views: rows ("list") or a grid of big icons ("grid").
function isView(view) {
    return view === "list" || view === "grid";
}

// The state file's text: the view and the `cap` highest usage entries at
// `now`. state: { usage, view }.
function serializeState(state, now, cap) {
    const usage = state.usage;
    const keys = Object.keys(usage).sort((a, b) => frecency(usage[b], now) - frecency(usage[a], now)).slice(0, cap);
    const items = {};
    for (const k of keys)
        items[k] = usage[k];
    return JSON.stringify({ version: 1, view: state.view, items: items });
}

// Saved { usage, view }; a missing or broken file gives no usage and the
// list view. Bad usage entries are dropped, an unknown view is "list".
function parseState(text) {
    const out = { usage: {}, view: "list" };
    try {
        const data = JSON.parse(text);
        if (!data || data.version !== 1)
            return out;
        if (isView(data.view))
            out.view = data.view;
        const items = typeof data.items === "object" && data.items !== null ? data.items : {};
        for (const k of Object.keys(items)) {
            const r = items[k];
            if (r && Number.isFinite(r.s) && r.s > 0 && Number.isFinite(r.t))
                out.usage[k] = { s: r.s, t: r.t };
        }
        return out;
    } catch (e) {
        return out;
    }
}

function byTitle(a, b) {
    return a.item.title.length - b.item.title.length || a.item.title.localeCompare(b.item.title);
}

// Shared by the individual tabs and their combined results.
function sortResults(results, hasQuery) {
    if (hasQuery)
        return results.sort((a, b) => b.score - a.score || byTitle(a, b));
    return results.sort((a, b) => b.score - a.score || (a.item.group || "").localeCompare(b.item.group || "") || a.item.title.localeCompare(b.item.title));
}

// Results for `query` over every provider's items, best first:
// [{ item, provider, usageKey, score, positions }]. `kinds` (optional)
// keeps only items of those kinds: one tab. Scattered-letter matches show
// only when nothing else matches (a typo still finds something). An empty
// query lists every item, most used first, then by group (an action's app)
// and name.
function rank(providers, query, usage, now, limit, kinds) {
    const normalized = query.trim().toLowerCase();
    const words = normalized.split(/\s+/).filter(w => w !== "");
    const swapped = words.map(swapLayout);
    const trySwapped = swapped.join(" ") !== words.join(" ");
    let out = [];
    for (const p of providers) {
        for (const item of p.items || []) {
            if (kinds && !kinds.includes(item.kind))
                continue;
            const usageKey = p.id + ":" + item.key;
            const result = { item: item, provider: p.id, usageKey: usageKey, score: 0, positions: [] };
            if (words.length === 0) {
                result.score = frecency(usage[usageKey], now);
                out.push(result);
                continue;
            }
            const file = item.kind === "file" || item.kind === "folder";
            let m = file ? scoreFile(normalized, item.title) : scoreItem(words, item);
            if (trySwapped && !file) {
                const s = scoreItem(swapped, item);
                if (s && (!m || s.score > m.score))
                    m = s;
            }
            if (!m)
                continue;
            result.score = m.score + usageBoost(usage, usageKey, now);
            result.positions = m.positions;
            result.scattered = m.scattered;
            out.push(result);
        }
    }
    if (out.some(r => !r.scattered))
        out = out.filter(r => !r.scattered);
    return sortResults(out, words.length > 0).slice(0, limit === undefined ? DEFAULT_LIMIT : limit);
}

function escapeHtml(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

// `text` as StyledText with the letters at `positions` in bold.
function highlight(text, positions) {
    const bold = new Set(positions);
    let out = "";
    let open = false;
    for (let i = 0; i < text.length; i++) {
        const b = bold.has(i);
        if (b && !open)
            out += "<b>";
        if (!b && open)
            out += "</b>";
        open = b;
        out += escapeHtml(text[i]);
    }
    return open ? out + "</b>" : out;
}

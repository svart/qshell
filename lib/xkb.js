// Short layout names ("en", "ru") from the XKB registry, as waybar's
// niri/language shows with {shortDescription}.
.pragma library

function decode(text) {
    return text.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&amp;/g, "&");
}

function item(configItem) {
    const short = /<shortDescription>([^<]*)<\/shortDescription>/.exec(configItem);
    const desc = /<description>([^<]*)<\/description>/.exec(configItem);
    return { short: short ? decode(short[1]) : "", description: desc ? decode(desc[1]) : "" };
}

// Map from layout description (what niri reports, e.g. "English (US)") to
// short name, from the text of evdev.xml. Variants without their own short
// name inherit their layout's.
function shortNames(xml) {
    const names = {};
    for (const layout of xml.match(/<layout>[\s\S]*?<\/layout>/g) || []) {
        const items = layout.match(/<configItem>[\s\S]*?<\/configItem>/g) || [];
        if (items.length === 0)
            continue;
        const main = item(items[0]);
        for (const configItem of items) {
            const it = item(configItem);
            const short = it.short || main.short;
            if (it.description && short)
                names[it.description] = short;
        }
    }
    return names;
}

// Short name for a layout description; the description itself if unknown.
function shortName(names, description) {
    return names[description] || description;
}

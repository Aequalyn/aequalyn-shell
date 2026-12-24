.pragma library
.import "ConsoleLook.js" as ConsoleLook

// Aequalyn FM's look: what its surfaces and its colors follow, how it is laid out, and how it
// moves. settings.json -> "files", the same in every desktop. A look of its own is kept with
// the panels' ("panelLook" -> "files"). The defaults are the window as it always was.
// Plain functions, so they can be tested.

var settings = {
    // whose shape and surface it wears: "plain" is the quiet window it always was
    look:        { options: ["plain", "panels", "bar", "dock", "cursor", "own"], fallback: "plain" },
    colors:      { options: ["theme", "bar", "dock", "custom"], fallback: "theme" },
    customBg:    { hex: true, fallback: "#141414" },
    customFg:    { hex: true, fallback: "#e0e0e0" },
    accentColor: { hex: true, fallback: "#ff6a1f" },
    // what of the window wears the look
    onFolder:    { bool: true, fallback: true },
    onSidebar:   { bool: true, fallback: true },
    onPreview:   { bool: true, fallback: true },
    onToolbar:   { bool: true, fallback: false },
    onMenus:     { bool: true, fallback: true },
    opacity:     { range: [30, 100], fallback: 100 },   // of the window's own background

    density:     { options: ["compact", "normal", "airy"], fallback: "normal" },
    textSize:    { range: [80, 130], fallback: 100 },
    gap:         { range: [4, 28], fallback: 12 },      // around and between its parts
    sidebarWidth:{ range: [160, 320], fallback: 200 },
    previewWidth:{ range: [240, 480], fallback: 300 },
    columnWidth: { range: [140, 360], fallback: 210 },
    tabs:        { options: ["always", "many"], fallback: "always" },
    footer:      { bool: true, fallback: true },
    details:     { bool: true, fallback: true },   // all there is to know in the preview, or only the first few
    focus:       { bool: true, fallback: false },       // the folder alone: no bar, tabs or foot
    colSize:     { bool: true, fallback: true },
    colDate:     { bool: true, fallback: true },
    colType:     { bool: true, fallback: true },
    stripes:     { bool: true, fallback: false },

    tiles:       { bool: true, fallback: false },       // a faint card behind every item
    nameLines:   { range: [1, 3], fallback: 2 },
    folders:     { options: ["theme", "system"], fallback: "theme" },
    folderColor: { options: ["accent", "text", "palette"], fallback: "accent" },
    thumbRound:  { range: [0, 50], fallback: 8 },
    thumbFill:   { bool: true, fallback: false },

    select:      { options: ["fill", "outline", "glow", "edge", "underline"], fallback: "fill" },
    hover:       { options: ["tint", "lift", "zoom", "tilt", "glow", "none"], fallback: "tint" },
    enter:       { options: ["slide", "fade", "zoom", "rise", "none"], fallback: "slide" },
    arrive:      { options: ["pop", "fade", "rise", "fall", "flip", "none"], fallback: "pop" },
    click:       { options: ["none", "ring", "pulse", "sparks"], fallback: "none" },
    speed:       { range: [0, 200], fallback: 100 },    // 0: nothing moves
    light:       { range: [0, 100], fallback: 0 },      // a light around the pointer
    lightSize:   { range: [80, 480], fallback: 220 }
};

// your own entries in the menu of files: { label, command, on: "any" | "files" | "folders" }
var actionsOn = ["any", "files", "folders"];
var MOST_ACTIONS = 24;
function cleanActions(list) {
    var out = [];
    if (!Array.isArray(list)) return out;
    for (var i = 0; i < list.length && out.length < MOST_ACTIONS; i++) {
        var a = list[i];
        if (!a || typeof a !== "object" || typeof a.label !== "string" || typeof a.command !== "string") continue;
        var label = a.label.trim().slice(0, 60), command = a.command.trim().slice(0, 2000);
        if (label === "" || command === "") continue;
        out.push({ label: label, command: command, on: actionsOn.indexOf(a.on) >= 0 ? a.on : "any" });
    }
    return out;
}
// the entries for what is picked, each with its place in the list. picked: [{ kind, path }]
function actionsFor(actions, picked) {
    var out = [];
    if (!picked.length || picked.some(function (it) { return !it.path; })) return out;
    var dirs = picked.filter(function (it) { return it.kind === "dir"; }).length;
    for (var i = 0; i < actions.length; i++) {
        var on = actions[i].on;
        if (on === "any" || (on === "folders" && dirs === picked.length) || (on === "files" && dirs === 0))
            out.push({ at: i, label: actions[i].label });
    }
    return out;
}

function clean(saved) {
    var src = saved && typeof saved === "object" && !Array.isArray(saved) ? saved : {}, out = {};
    for (var k in settings) {
        var s = settings[k], v = src[k];
        if (s.options) out[k] = s.options.indexOf(v) >= 0 ? v : s.fallback;
        else if (s.hex) out[k] = typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v) ? v.toLowerCase() : s.fallback;
        else if (s.bool) out[k] = typeof v === "boolean" ? v : s.fallback;
        else out[k] = typeof v === "number" && isFinite(v) ? Math.max(s.range[0], Math.min(s.range[1], Math.round(v))) : s.fallback;
    }
    out.actions = cleanActions(src.actions);
    return out;
}

// sizes for each density, in px: a row of the list, of the sidebar, the room under a picture
// for its frame, and around it
var sizes = {
    compact: { row: 28, place: 32, icon: 20, cell: 28 },
    normal:  { row: 36, place: 40, icon: 26, cell: 44 },
    airy:    { row: 46, place: 48, icon: 32, cell: 64 }
};
// the height of `n` lines of a name of `px`
function nameRoom(n, px) { return Math.ceil(n * px * 1.35); }

// a folder's own color out of a palette: the same folder has the same one every time
function colorAt(name, n) {
    var h = 0;
    for (var i = 0; i < name.length; i++) h = (h * 31 + name.charCodeAt(i)) >>> 0;
    return n > 0 ? h % n : 0;
}

// the folders above `path` that the columns show left of it, nearest last
function above(path, home, room) {
    var out = [], p = path;
    if (room <= 0 || p.charAt(0) !== "/") return out;
    while (p !== "/" && out.length < room) {
        if (p === home) break;      // home is where the columns start, inside it
        p = p.slice(0, p.lastIndexOf("/")) || "/";
        out.unshift(p);
    }
    return out;
}

function corner(look) { return look ? ConsoleLook.corner(look) : 10; }

// ---- the sidebar's order, as you dragged it ------------------------------------------------
var sections = ["folders", "bookmarks", "devices", "network"];

// a list read back from the settings file is a list to QML, but not an Array
function listOf(x) { return x && typeof x === "object" && x.length >= 0 ? Array.prototype.slice.call(x) : []; }

// `items` by the keys saved; one the order does not know yet keeps its place after them
function ordered(items, order, keyOf) {
    var at = {};
    listOf(order).forEach(function (k, i) { if (at["k" + k] === undefined) at["k" + k] = i; });
    function rank(x) { var r = at["k" + keyOf(x)]; return r === undefined ? Infinity : r; }
    return items.map(function (x, i) { return { x: x, i: i, r: rank(x) }; })
        .sort(function (a, b) { return a.r === b.r ? a.i - b.i : a.r < b.r ? -1 : 1; })
        .map(function (e) { return e.x; });
}
function moved(items, from, to) {
    var out = items.slice();
    if (from < 0 || from >= out.length || to < 0 || to >= out.length) return out;
    out.splice(to, 0, out.splice(from, 1)[0]);
    return out;
}
// the order to save: the keys shown now, and each one away for the moment (a drive not plugged
// in) still after the one it followed
function remember(old, keys) {
    var out = keys.slice();
    old = listOf(old);
    old.forEach(function (k, i) {
        if (out.indexOf(k) >= 0) return;
        for (var j = i - 1; j >= 0; j--) {
            var p = out.indexOf(old[j]);
            if (p >= 0) { out.splice(p + 1, 0, k); return; }
        }
        out.unshift(k);
    });
    return out.slice(0, 200);
}
// all of `items` with those in `shown` in their new order, each of the others where it was
function refill(items, shown) {
    var next = 0;
    return items.map(function (x) { return shown.indexOf(x) >= 0 ? shown[next++] : x; });
}

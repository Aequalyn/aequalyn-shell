.pragma library
.import "Colors.js" as Colors
.import "Style.js" as Style
.import "BarLooks.js" as BarLooks

// The gaming session's console: what its look and its colors follow, and what is its own.
// settings.json -> "console", the same in every desktop, so it can be set from any of them.
// Plain functions, so they can be tested.

var settings = {
    // whose shape and surface its cards wear: every panel's, the bar's, the first dock's, or
    // a look of its own (the panels' look with what is changed for "console" in panelLook)
    look:        { options: ["panels", "bar", "dock", "own"], fallback: "panels" },
    colors:      { options: ["theme", "bar", "dock", "custom"], fallback: "theme" },
    customBg:    { hex: true, fallback: "#141414" },
    customFg:    { hex: true, fallback: "#e0e0e0" },
    accentColor: { hex: true, fallback: "#ff6a1f" },
    covers:      { options: ["small", "medium", "large"], fallback: "medium" },
    // a game's picture inside its card, with the card's surface around it, or over all of it
    cards:       { options: ["framed", "full"], fallback: "framed" },
    wallpaper:   { range: [0, 100], fallback: 40 },     // how much of the wallpaper shows
    textSize:    { range: [80, 130], fallback: 100 },
    logo:        { bool: true, fallback: true },
    battery:     { bool: true, fallback: true },
    hints:       { bool: true, fallback: true }         // the buttons' line at the foot
};

function clean(saved) {
    var src = saved && typeof saved === "object" && !Array.isArray(saved) ? saved : {}, out = {};
    for (var k in settings) {
        var s = settings[k], v = src[k];
        if (s.options) out[k] = s.options.indexOf(v) >= 0 ? v : s.fallback;
        else if (s.hex) out[k] = typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v) ? v.toLowerCase() : s.fallback;
        else if (s.bool) out[k] = typeof v === "boolean" ? v : s.fallback;
        else out[k] = typeof v === "number" && isFinite(v) ? Math.max(s.range[0], Math.min(s.range[1], Math.round(v))) : s.fallback;
    }
    return out;
}

// the choice after this one, round and round: a controller's way through them
function next(key, now, back) { return after(settings[key].options, now, back); }
function after(o, now, back) { return o[(o.indexOf(now) + (back ? o.length - 1 : 1)) % o.length]; }

// the parts of a look picked in the console itself, each from all the bar and the docks have
var parts = ["ends", "surface", "fill", "lines", "ornaments"];
var fillNames = { solid: "Solid", gradient: "Gradient", glass: "Glass" };
function nextPart(key, now, back) { return after(Style.settings[key].options, now, back); }
function partName(key, value) {
    var from = { ends: Style.ends, surface: Style.surfaces, lines: Style.lines, ornaments: Style.ornaments }[key];
    return (from ? from.labels[value] : fillNames[value]) || value;
}

// What the bar and the docks have on top of a panel's look, checked: the tint of the accent,
// where the palette goes, which way the line fades, where the shadow falls, the accent's cap
var extras = ["barTint", "paletteUse", "outlineGradientDir", "shadowDir", "accentCap", "bracket"];
function withExtras(look, raw) {
    var out = {}, from = BarLooks.clean(raw || {});
    for (var k in look) out[k] = look[k];
    for (var i = 0; i < extras.length; i++) out[extras[i]] = from[extras[i]];
    return out;
}

// ---- colors ------------------------------------------------------------------------------

function rgb(h) { return [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)]; }
function hex(c) { return "#" + c.map(function (v) { return ("0" + Math.round(v).toString(16)).slice(-2); }).join(""); }
function mix(a, b, t) { var x = rgb(a), y = rgb(b); return hex([0, 1, 2].map(function (i) { return x[i] + (y[i] - x[i]) * t; })); }
function light(h) {
    var c = rgb(h).map(function (v) { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); });
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}
function contrast(a, b) {
    var x = light(a), y = light(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

// The console's five colors from { bg, fg, ac }. A screen across the room is read from far: a
// text too close to its background gives way to black or white, whichever reads better.
function fromPair(c) {
    var fg = contrast(c.bg, c.fg) >= 4.5 ? c.fg : (contrast(c.bg, "#ffffff") >= contrast(c.bg, "#000000") ? "#ffffff" : "#000000");
    return { bg: c.bg, surface: mix(c.bg, fg, 0.07), text: fg, muted: mix(c.bg, fg, 0.6), accent: contrast(c.bg, c.ac) >= 1.5 ? c.ac : fg };
}
// the theme's own five
function fromTheme(t) {
    if (!t || !t.bgBase) return { bg: "#0e1718", surface: "#141f22", text: "#e0e1e5", muted: "#6c7274", accent: "#4fc1b0" };
    return { bg: Colors.hex(t.bgBase), surface: Colors.hex(t.bgSurface), text: Colors.hex(t.textPrimary),
             muted: Colors.hex(t.textMuted), accent: Colors.hex(t.accentPrimary) };
}

// what the console wears. t: the theme; bar: the bar's look (colorMode and its own colors);
// dock: the first dock's ({ followBar, style, ... }), null when there is none: the bar's then
function colors(cfg, t, bar, dock) {
    var from = cfg.colors, src = null, mode = "theme";
    if (from === "dock" && (!dock || dock.followBar !== false)) from = "bar";
    if (from === "custom") { src = cfg; mode = "custom"; }
    else if (from === "bar" && bar) { src = bar; mode = bar.colorMode; }
    else if (from === "dock") { src = dock; mode = dock.style; }
    if (["custom", "monochrome", "borders"].indexOf(mode) < 0) return fromTheme(t);
    var c = Colors.forMode(t, mode, src);
    // the theme's own background keeps the theme's own shades: only the accent is another
    if (mode === "borders") { var out = fromTheme(t); out.accent = c.ac; return out; }
    return fromPair(c);
}
// a theme with those five in it, for a painter that takes one (PanelBody.qml)
function themed(t, c) {
    var out = {}, keys = ["accentCyan", "accentGreen", "accentOrange", "accentRed", "borderColors"];
    for (var i = 0; i < keys.length; i++) out[keys[i]] = t && t[keys[i]] ? t[keys[i]] : c.accent;
    if (!t || !t.borderColors) out.borderColors = [];
    out.bgBase = c.surface; out.textPrimary = c.text; out.accentPrimary = c.accent;
    return out;
}

// ---- the look ----------------------------------------------------------------------------

// the first dock of docks.json: the docks are off in the gaming session, their file is not
function firstDock(text) {
    try {
        var d = JSON.parse(text || "").docks[0];
        return d && typeof d === "object" && !Array.isArray(d) ? d : null;
    } catch (e) { return null; }
}
// whose look it wears now: "panels", "own", "bar" or "dock" (a dock that follows the bar, or
// none at all, is the bar)
function leader(cfg, dock) { return cfg.look === "dock" && (!dock || dock.followBar !== false) ? "bar" : cfg.look; }

// the card chosen: the same look, with the accent around it and a little of it inside
function chosen(look) {
    var out = {};
    for (var k in look) out[k] = look[k];
    out.lines = "solid"; out.border = "accent"; out.borderWidth = 3; out.outlineGradient = false;
    out.barTint = Math.min(40, (look.barTint || 0) + 16); out.linesOpacity = 100;
    return out;
}
// A game's tile wears the look whole; its picture lies on it, cut to the same shape, and the
// lines and ornaments go over the picture.
function plainOf(look) {
    var out = {};
    for (var k in look) out[k] = look[k];
    out.surface = "filled"; out.fill = "solid"; out.pattern = "none"; out.depth = "flat"; out.shadow = "none"; out.barTint = 0;
    return out;
}
// the shape alone, to cut the picture with
function shape(look) {
    var out = plainOf(look);
    out.lines = "none"; out.ornaments = "none"; out.opacity = 100;
    out.liveSurface = "none";   // it cuts the pictures: a still shape
    return out;
}
// what goes over it: the lines and the ornaments, on nothing
function frame(look) {
    var out = plainOf(look);
    out.opacity = 0;
    return out;
}
// the corners of what is too small for the look's ends (a button's name)
var squareEnds = ["square", "chamfer", "slant", "stepped", "castle", "teeth", "zigzag", "folded"];
function corner(look) { return squareEnds.indexOf(look.ends) >= 0 ? 0 : Math.min(28, typeof look.radius === "number" ? look.radius : 12); }
// how wide a cover wants to be, in px
var widths = { small: 180, medium: 230, large: 310 };

.pragma library

// The terminals' text cursor (settings.json, "terminalCursor"): its light, trail, halo and
// colours. The Terminal cursor page sets it, bin/aequalyn-terminal-cursor in the core repo
// gives it to the terminals and cleans it the same way (its DEFAULTS, CHOICES and RANGES).

var defaults = {
    on: false, follow: "own", without: [],
    lantern: true, lanternReach: 8, lanternStrength: 80, embers: true,
    trail: "comet", trailLife: 45, trailSize: 50, trailStrength: 85,
    halo: "glow", haloSize: 300, haloStrength: 60, haloShow: "typing",
    colorMode: "theme", customColor: "#7aa2f7", customColor2: "#f7768e",
    shape: "", blink: ""
};
var choices = {
    follow: ["own", "cursor"],
    trail: ["none", "comet", "beads", "ribbon", "sparks", "echoes", "bubbles"],
    halo: ["none", "glow", "ring", "pulse", "spotlight", "crosshair", "target"],
    haloShow: ["typing", "always"],
    colorMode: ["theme", "palette", "border", "custom", "gradient", "rainbow", "fade", "speed"],
    shape: ["", "block", "beam", "underline"],
    blink: ["", "on", "off"]
};
var ranges = {
    lanternReach: [2, 30], lanternStrength: [10, 100], trailLife: [15, 150], trailSize: [10, 150],
    trailStrength: [10, 100], haloSize: [100, 1200], haloStrength: [10, 100]
};
// the mouse cursor's sizes are pixels: this many are one line of text
var ROW = 20;

function isHex(v) { return typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v); }

function clean(raw) {
    const r = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {};
    const out = {};
    for (const k in defaults) {
        const v = r[k], d = defaults[k];
        if (choices[k]) out[k] = choices[k].indexOf(v) >= 0 ? v : d;
        else if (ranges[k]) out[k] = typeof v === "number" && isFinite(v) ? Math.max(ranges[k][0], Math.min(ranges[k][1], v)) : d;
        else if (typeof d === "boolean") out[k] = typeof v === "boolean" ? v : d;
        else if (k === "without") out[k] = Array.isArray(v) ? v.filter(x => typeof x === "string") : [];
        else out[k] = isHex(v) ? v.toLowerCase() : d;
    }
    return out;
}

function edit(cfg, key, value) {
    const out = clean(cfg);
    out[key] = value;
    return clean(out);
}

// a terminal in or out
function use(cfg, id, on) {
    const rest = clean(cfg).without.filter(x => x !== id);
    return edit(cfg, "without", on ? rest : rest.concat([id]));
}

// what the mouse cursor wears (Plume's settings as they are worn), in a terminal's sizes
function fromMouse(cfg, worn) {
    if (!worn) return clean(cfg);
    return clean(Object.assign({}, clean(cfg), {
        trail: worn.trail, trailLife: worn.trailLife, trailStrength: worn.trailStrength, trailSize: worn.trailSize * 100 / ROW,
        halo: worn.halo, haloStrength: worn.haloStrength, haloSize: worn.haloSize * 100 / ROW,
        colorMode: worn.colorMode, customColor: worn.customColor, customColor2: worn.customColor2
    }));
}

// the part of the mouse cursor the terminals can wear, as aequalyn-terminal-cursor reads it
// (~/.local/state/aequalyn-plume/worn.json); colours are [r, g, b]
function toFile(worn, colors) {
    const hex = c => "#" + [0, 1, 2].map(i => ("0" + Math.round(Math.max(0, Math.min(255, c[i]))).toString(16)).slice(-2)).join("");
    const out = {};
    for (const k of ["trail", "trailLife", "trailSize", "trailStrength", "halo", "haloSize", "haloStrength", "colorMode", "customColor", "customColor2"])
        out[k] = worn[k];
    out.accent = colors.accent ? hex(colors.accent) : "";
    out.palette = (colors.palette || []).map(hex);
    out.border = (colors.border || []).map(hex);
    return JSON.stringify(out);
}

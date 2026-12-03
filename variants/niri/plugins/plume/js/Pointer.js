.pragma library

// The pointer itself, on niri and labwc: which cursor themes are installed, and the
// commands that set the theme, the size and how the pointer hides (written to the
// compositor's own config by aequalyn-niri-cursor or aequalyn-labwc-cursor). Every command
// is an argument array; what goes into them is checked here first.

var THEME_RE = /^[A-Za-z0-9][A-Za-z0-9._+ -]{0,63}$/;

function iconDirs(home, dataHome) {
    const out = [];
    const add = (d) => { if (d && d.indexOf("/") === 0 && out.indexOf(d) < 0) out.push(d); };
    add(dataHome ? dataHome + "/icons" : (home ? home + "/.local/share/icons" : ""));
    add(home ? home + "/.icons" : "");
    add("/usr/local/share/icons");
    add("/usr/share/icons");
    return out;
}

// find prints the folder of every theme: XCursor themes have cursors/, Hyprcursor
// themes have manifest.hl (or manifest.toml)
function scanArgs(dirs) {
    return ["find"].concat(dirs).concat(["-mindepth", "2", "-maxdepth", "2", "(",
        "-name", "cursors", "-o", "-name", "manifest.hl", "-o", "-name", "manifest.toml", ")", "-printf", "%h\\n"]);
}

function validTheme(name) { return typeof name === "string" && THEME_RE.test(name) && name !== "default"; }

// the folders the cursor made in Plume lives in; not listed as themes of their own
var OWN_RE = /^plume-[a-z]$/;

// theme names from the find output, sorted, each once
function parseThemes(text) {
    const seen = {}, out = [];
    const lines = String(text || "").split("\n");
    for (let i = 0; i < lines.length && out.length < 300; i++) {
        const name = lines[i].trim().replace(/\/+$/, "").split("/").pop();
        if (!validTheme(name) || OWN_RE.test(name) || seen[name]) continue;
        seen[name] = true;
        out.push(name);
    }
    return out.sort((a, b) => a.toLowerCase() < b.toLowerCase() ? -1 : 1);
}

// The cursor as the compositor wears it: a theme and its size ("" for the compositor's
// own config), and on niri how it hides (labwc cannot hide the pointer by itself).
// hideTyping "on", "off" or "keep"; hideAfter seconds or "keep" ("0" is never).
var HIDES = { on: true, off: true, keep: true };
function applyArgs(compositor, theme, size, hideTyping, hideAfter) {
    const out = compositor === "niri" ? ["aequalyn-niri-cursor", "apply"]
              : compositor === "labwc" ? ["aequalyn-labwc-cursor", "apply"] : null;
    if (!out) return null;
    if (theme !== "") {
        const n = Math.round(Number(size));
        if (!validTheme(theme) || !(n >= 8 && n <= 256)) return null;
        out.push("--theme", theme, "--size", String(n));
    }
    if (compositor === "niri") {
        out.push("--hide-typing", HIDES[hideTyping] ? hideTyping : "keep");
        const s = parseInt(hideAfter, 10);
        out.push("--hide-after", hideAfter !== "keep" && s >= 0 && s <= 600 ? String(s) : "keep");
    }
    return out;
}

// The theme to go back to with "As the system sets it": the session's XCURSOR_THEME, unless
// that is one of Plume's own folders; then the one remembered from before, or the system
// default.
function baseTheme(env, remembered) {
    const ok = (t) => typeof t === "string" && THEME_RE.test(t) && !OWN_RE.test(t);
    if (ok(env)) return env;
    if (ok(remembered)) return remembered;
    return "default";
}

// The XCursor copy of the cursor made in Plume: tools/xcursor.py, run on one of its own
// folders, for programs that only know XCursor.
function xcursorArgs(script, dir, size) {
    const n = Math.round(Number(size));
    const name = String(dir || "").replace(/\/+$/, "").split("/").pop();
    if (typeof script !== "string" || script.indexOf("/") !== 0 || !/\/tools\/xcursor\.py$/.test(script)) return null;
    if (typeof dir !== "string" || dir.indexOf("/") !== 0 || dir.indexOf("/../") >= 0 || !OWN_RE.test(name)) return null;
    if (!(n >= 8 && n <= 256)) return null;
    return ["python3", "-I", script, dir, String(n)];
}

// GTK's cursor theme and size, which GTK 3 programs read instead of asking Hyprland.
// Only these two keys, and only a theme name or a size, ever reach gsettings.
var GTK_KEYS = { "cursor-theme": true, "cursor-size": true };

function gtkGetArgs(key) {
    if (!GTK_KEYS[key]) return null;
    return ["gsettings", "get", "org.gnome.desktop.interface", key];
}

function gtkSetArgs(key, value) {
    if (key === "cursor-theme" && (validTheme(value) || value === "default"))
        return ["gsettings", "set", "org.gnome.desktop.interface", key, value];
    const n = Math.round(Number(value));
    if (key === "cursor-size" && n >= 8 && n <= 256)
        return ["gsettings", "set", "org.gnome.desktop.interface", key, String(n)];
    return null;
}

// "'Adwaita'\n" -> "Adwaita", "24\n" -> 24, anything else -> null
function parseGsetting(key, text) {
    const t = String(text || "").trim();
    if (t.length > 80) return null;
    if (key === "cursor-theme") {
        const m = /^'([^']*)'$/.exec(t);
        if (!m || !(validTheme(m[1]) || m[1] === "default")) return null;
        return OWN_RE.test(m[1]) ? "default" : m[1];   // left on one of ours: nothing to go back to
    }
    if (key === "cursor-size") return /^(?:uint32 |int32 )?\d{1,3}$/.test(t) ? parseInt(t.split(" ").pop()) : null;
    return null;
}

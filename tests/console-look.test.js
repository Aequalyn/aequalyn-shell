// node tests/console-look.test.js -- the gaming console's look and colors: what they follow,
// always readable, and kept by every desktop that saves the settings.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const load = require("./jsload.js");
const at = (v, f) => path.join(__dirname, "../variants", v, f);
const C = load(at("hyprland", "style/ConsoleLook.js"));
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const eq = (a, b, msg) => { assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b, msg); n++; };

const theme = { bgBase: "#121515", bgSurface: "#1a1f1f", textPrimary: "#dde5e3", textMuted: "#6c7a78",
                accentPrimary: "#4fc1b0", accentCyan: "#00ffff", accentGreen: "#00ff00", accentOrange: "#ff8800",
                accentRed: "#ff0000", borderColors: ["#abcdef", "#fedcba"] };
const own = { bg: "#121515", surface: "#1a1f1f", text: "#dde5e3", muted: "#6c7a78", accent: "#4fc1b0" };

// ---- cleaning
const d = C.clean(null);
ok(d.look === "panels" && d.colors === "theme", "it follows the panels and the theme until told otherwise");
eq(C.clean({ look: "nope", colors: 4, customBg: "red", wallpaper: "x", textSize: 999, logo: "no", extra: 1 }),
   Object.assign({}, JSON.parse(JSON.stringify(d)), { textSize: 130 }), "anything it may not be is the default");
eq(C.clean([1]), JSON.parse(JSON.stringify(d)), "a list is no settings");
eq(C.clean(C.clean({ look: "dock", customBg: "#ABCDEF" })), JSON.parse(JSON.stringify(C.clean({ look: "dock", customBg: "#abcdef" }))), "cleaning twice changes nothing");
let seen = [], k = "panels";
for (let i = 0; i < 4; i++) { seen.push(k); k = C.next("look", k); }
ok(new Set(seen).size === 4 && k === "panels", "a controller goes through every look and back");

// ---- colors
const cfg = o => C.clean(o);
const bar = o => Object.assign({ colorMode: "theme", customBg: "#ffffff", customFg: "#111111", accentColor: "#ff00ff" }, o);
eq(C.colors(cfg({}), theme, bar(), null), own, "the theme's own");
eq(C.colors(cfg({ colors: "bar" }), theme, bar(), null), own, "a bar in the theme's colors is the theme");
const white = C.colors(cfg({ colors: "bar" }), theme, bar({ colorMode: "custom" }), null);
ok(white.bg === "#ffffff" && white.text === "#111111" && white.accent === "#ff00ff", "a bar in colors of its own");
eq(C.colors(cfg({ colors: "dock" }), theme, bar({ colorMode: "custom" }), null), JSON.parse(JSON.stringify(white)), "no dock: the bar's");
eq(C.colors(cfg({ colors: "dock" }), theme, bar({ colorMode: "custom" }), { followBar: true }), JSON.parse(JSON.stringify(white)), "a dock that follows the bar: the bar's");
ok(C.colors(cfg({ colors: "dock" }), theme, bar(), { followBar: false, style: "custom", customBg: "#000022", customFg: "#eeeeff", accentColor: "#33ddff" }).bg === "#000022", "a dock's own");
ok(C.colors(cfg({ colors: "bar" }), theme, bar({ colorMode: "monochrome" }), null).accent === "#ffffff", "a monochrome bar");
const bord = C.colors(cfg({ colors: "bar" }), theme, bar({ colorMode: "borders" }), null);
ok(bord.accent === "#abcdef" && bord.bg === own.bg && bord.surface === own.surface, "the border colors change the accent only");
ok(C.colors(cfg({}), null, null, null).bg === "#0e1718", "no theme yet: colors all the same");
for (const [bg, fg] of [["#101010", "#121212"], ["#ffffff", "#fafafa"], ["#777777", "#7a7a7a"], ["#ff0000", "#ee0000"]]) {
    const c = C.colors(cfg({ colors: "custom", customBg: bg, customFg: fg, accentColor: bg }), theme, null, null);
    ok(C.contrast(c.bg, c.text) >= 4.5, "text always reads on " + bg);
    ok(C.contrast(c.bg, c.accent) >= 1.5, "what is chosen always shows on " + bg);
}

// ---- the look
ok(C.leader(cfg({ look: "dock" }), null) === "bar" && C.leader(cfg({ look: "dock" }), { followBar: true }) === "bar"
   && C.leader(cfg({ look: "dock" }), { followBar: false }) === "dock" && C.leader(cfg({ look: "own" }), null) === "own", "who leads");
ok(C.leader(cfg({ look: "dock" }), { style: "custom" }) === "bar", "a dock that doesn't say follows the bar, as in the docks themselves");
ok(C.firstDock("") === null && C.firstDock("{") === null && C.firstDock('{"docks":[]}') === null && C.firstDock('{"docks":[{"radius":4}]}').radius === 4, "the first dock, from any file");
const look = { ends: "rounded", lines: "none", border: "subtle", borderWidth: 1, radius: 16 };
const on = C.chosen(look);
ok(on.border === "accent" && on.lines === "solid" && look.lines === "none", "the one chosen stands out, on a copy");
const loud = { ends: "leaf", radius: 90, lines: "solid", ornaments: "crown", shadow: "strong", pattern: "dots", surface: "frost", fill: "gradient", opacity: 70 };
ok(C.shape(loud).ends === "leaf" && C.shape(loud).lines === "none" && C.shape(loud).ornaments === "none" && C.shape(loud).opacity === 100, "a picture is cut to the look's whole shape");
ok(C.frame(loud).lines === "solid" && C.frame(loud).ornaments === "crown" && C.frame(loud).opacity === 0 && C.frame(loud).shadow === "none", "its lines and ornaments go over the picture");
ok(loud.shadow === "strong" && loud.opacity === 70, "the look itself is left as it was");
ok(C.corner({ ends: "square", radius: 9 }) === 0 && C.corner(loud) === 28, "the corners of a small thing");
ok(C.themed(theme, own).bgBase === own.surface && C.themed(null, own).borderColors.length === 0, "the painter's theme");

// ---- every desktop keeps it
const lib = fs.readFileSync(at("hyprland", "style/ConsoleLook.js"), "utf8");
for (const v of ["hyprland", "niri", "labwc"]) {
    ok(fs.readFileSync(at(v, "style/ConsoleLook.js"), "utf8") === lib, v + ": the same library");
    const s = fs.readFileSync(at(v, "settings/AequalynSettings.qml"), "utf8");
    ok(s.includes("console: root.consoleCfg,") && s.includes("root.consoleCfg = ConsoleLook.clean(d.console)"), v + ": saved and read back");
    ok(/panelFamilies: \[[^\]]*"console"[^\]]*\]/.test(s), v + ": a panel look of its own");
}

// ---- the console wears it
const view = fs.readFileSync(at("hyprland", "plugins/console/ConsoleView.qml"), "utf8");
const host = fs.readFileSync(at("hyprland", "plugins/console/Console.qml"), "utf8");
const wear = fs.readFileSync(at("hyprland", "plugins/console/ConsoleWear.qml"), "utf8");
ok(/component Card: Item \{[\s\S]*?PanelBody \{/.test(view), "its cards are painted as the panels, the bar and the docks are");
for (const id of ["cover", "abox"]) ok(new RegExp("Tile \\{\\s*id: " + id + "\\b").test(view), "a tile in the whole look: " + id);
ok(/layer\.effect: MultiEffect \{ maskEnabled: true; maskSource: tileShape/.test(view), "a cover is cut to the look's shape");
for (const id of ["row", "srow", "termFrame", "picker", "prow"]) ok(new RegExp("Card \\{\\s*id: " + id + "\\b").test(view), "a card in the look: " + id);
ok(!/font\.pixelSize: \d/.test(view), "every text follows the text size");
for (const k of ["look: wear.look", "panelTheme: wear.panelTheme", "wallpaperShown: wear.cfg.wallpaper", "textSize: wear.cfg.textSize", "coverSize: wear.cfg.covers"]) ok(host.includes(k), "handed over: " + k);
ok(wear.includes("docks.json") && wear.includes("watchChanges: true") && wear.includes("KitFollow.barSource"), "the dock's look from its file (the docks are off there), the bar's as it is worn");
ok(/onStepSetting: \(setting, back\) => root\.stepSetting\(setting, back\)/.test(host) && /setConsole\(s\.action, ConsoleLook\.next\(s\.action, wear\.cfg\[s\.action\], back\)\)/.test(host), "the controller goes through the looks and the colors, both ways");
// ---- a corner's ornament sits where the shape's long edge really starts, whatever its ends
const P = load(at("hyprland", "style/Paint.js")), T = load(at("hyprland", "style/Trace.js"));
for (const key of load(at("hyprland", "style/Style.js")).ends.options) for (const dir of ["right", "left", "both"]) {
    if (["rounded", "square", "capsule"].includes(key)) continue;
    P.withEndCap(48, () => {
        const W = 200, H = 260;
        const pts = T.trace(c => P.outline(c, 0, 0, W, H, 0, key, "", "", dir, "end")).pts.map(p => Array.isArray(p) ? p : [p.x, p.y]);
        for (const bottom of [false, true]) {
            const row = pts.filter(p => Math.abs(p[1] - (bottom ? H : 0)) < 0.6).map(p => p[0]);
            const l = P.cornerIn(key, "L", dir, "end", H, W, 0, bottom), r = P.cornerIn(key, "R", dir, "end", H, W, 0, bottom);
            ok(row.length > 0 && l >= Math.min(...row) - 1 && W - r <= Math.max(...row) + 1, key + " " + dir + (bottom ? " bottom" : " top") + ": on the edge");
        }
    });
}
ok(P.cornerIn("arrow", "L", "both", "end", 40, 600, 0, false) === 0, "a bar and a dock keep their ornaments where they were");
// ---- all the bar and the docks have
const S = load(at("hyprland", "style/Style.js")), B = load(at("hyprland", "style/BarLooks.js"));
for (const k of C.parts) {
    const o = S.settings[k].options;
    let v = o[0]; const seen = [];
    for (let i = 0; i < o.length; i++) { seen.push(v); v = C.nextPart(k, v, false); }
    ok(v === o[0] && new Set(seen).size === o.length, "every " + k + " is reached in the console: " + o.length);
    ok(C.nextPart(k, o[0], true) === o[o.length - 1], k + ": and back");
    ok(o.every(x => C.partName(k, x) !== x), k + ": each by its name");
    ok(host.includes('part: "' + k + '"'), k + ": on the console's settings");
}
const worn = C.withExtras({ ends: "leaf" }, { barTint: 18, paletteUse: "fill", outlineGradientDir: "across", shadowDir: "windows", accentCap: "both", bracket: 12 });
ok(worn.ends === "leaf" && worn.barTint === 18 && worn.paletteUse === "fill" && worn.outlineGradientDir === "across" && worn.shadowDir === "windows" && worn.accentCap === "both" && worn.bracket === 12, "all the bar has on top of a panel's look");
ok(C.withExtras({}, null).barTint === 0 && C.withExtras({}, null).accentCap === "none", "none of it when there is none");
ok(C.extras.every(k => B.clean({})[k] !== undefined) && /whole\(KitFollow\.barSource\.style\)/.test(wear), "the bar's comes whole");
const opts = k => JSON.stringify([...C.settings[k].options].sort());
for (const [k, names] of [["look", "lookNames"], ["colors", "colorNames"]])
    ok(JSON.stringify([...new RegExp(names + ": \\(\\{([^}]*)\\}").exec(view)[1].matchAll(/(\w+): "/g)].map(m => m[1]).sort()) === opts(k), "every " + k + " has its name there");
// ---- its page, in every desktop's control center
for (const v of ["hyprland", "niri", "labwc"]) {
    const page = fs.readFileSync(at(v, "settings/center/pages/Gaming.qml"), "utf8");
    for (const k of Object.keys(C.settings)) ok(page.includes('"' + k + '"'), v + ": set on the page: " + k);
    ok(/pages: \[[^\]]*"gaming"\]/.test(fs.readFileSync(at(v, "settings/center/Pages.js"), "utf8")), v + ": the page is listed");
}
console.log("console look: " + n + " checks passed");

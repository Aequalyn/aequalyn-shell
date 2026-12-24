// node tests/panel-outside.test.js -- a bar panel must not get the clicks made beside it.
// While a popup grabs, Hyprland sends it the pointer from everywhere, and its buttons worked
// from outside the panel. There a clear layer (ClickCatcher) takes those clicks instead; niri
// and labwc keep the pointer out themselves, so their panels keep the grab.
const fs = require("fs"), path = require("path");
let bad = 0;
const ok = (c, msg) => { if (!c) { bad++; console.log("FAIL", msg); } };
const read = f => fs.readFileSync(path.join(__dirname, "..", "variants", f), "utf8").replace(/\/\/[^\n]*/g, "");

const popup = read("hyprland/plugins/bar/quick/QuickPopup.qml");
ok(!/grabFocus/.test(popup), "hyprland: the quick panels take no grab");
ok(/ClickCatcher\s*\{[^}]*active:\s*pop\.visible[^}]*onDismissed:\s*pop\.dismissed\(\)/.test(popup), "hyprland: a click beside an open panel closes it");
ok(/pop\.typing/.test(popup), "hyprland: a password box beside the panel keeps the keyboard");
for (const w of ["WifiQuick", "GlanceQuick"])
    ok(/\btyping:/.test(read(`hyprland/plugins/bar/widgets/${w}.qml`)), `hyprland: ${w} says when its password box is open`);

const layer = read("hyprland/plugins/bar/quick/ClickCatcher.qml");
ok(/WlrLayer\.Top\b/.test(layer), "the layer is the bar's own, under every popup");
ok(!/namespace:\s*"(aequalyn|quickshell)-/.test(layer), "no blur rule matches the layer");
ok(/^ClickCatcher 1\.0 ClickCatcher\.qml$/m.test(read("hyprland/plugins/bar/quick/qmldir")), "the layer is in the qmldir");

for (const p of ["clipscape", "showcase"]) {
    const s = read(`hyprland/plugins/${p}/qml/panel/Panel.qml`);
    ok(/ClickCatcher\s*\{/.test(s) && /grab\.windows = \[popup\]\.concat\(Array\.from\(around\.windows\)\)/.test(s), `hyprland: ${p}'s grab lets the layer in`);
}
for (const v of ["niri", "labwc"])
    ok(/grabFocus/.test(read(`${v}/plugins/bar/quick/QuickPopup.qml`)), `${v}: the quick panels keep their grab`);

console.log(bad ? `panel outside: ${bad} failures` : "panel outside: ok");
process.exit(bad ? 1 : 0);

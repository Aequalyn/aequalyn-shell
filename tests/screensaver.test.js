// The screensaver: thirty scenes, each listed and present, each a loop with no seam (only whole
// turns and waves of t), in every variant, with its settings page under Look.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const root = path.join(__dirname, "..");
for (const v of ["hyprland", "niri", "labwc"]) {
    const base = path.join(root, "variants", v);
    const dir = path.join(base, "plugins/screensaver");
    const S = new Function(fs.readFileSync(path.join(dir, "Scenes.js"), "utf8").replace(".pragma library", "")
        + "; return { list, byId, file, pick };")();
    ok(S.list.length === 30, v + ": thirty scenes");
    ok(new Set(S.list.map(s => s.id)).size === 30 && new Set(S.list.map(s => s.name)).size === 30, v + ": each scene is its own");
    const files = fs.readdirSync(path.join(dir, "scenes")).filter(f => f.endsWith(".qml")).map(f => f.slice(0, -4)).sort();
    ok(JSON.stringify(S.list.map(s => S.file(s.id)).sort()) === JSON.stringify(files), v + ": every scene has its file and every file a scene");
    ok(["theme", "color", "mono"].every(m => S.list.some(s => s.mode === m)), v + ": scenes in the theme's colours, in turning colours and in greys");
    for (let i = 0; i < 50; i++) { const a = S.pick("orbit"); ok(a !== "orbit" && S.byId(a), v + ": random never repeats the scene just shown"); }

    for (const f of files) {
        const src = fs.readFileSync(path.join(dir, "scenes", f + ".qml"), "utf8");
        ok(/^Scene \{/m.test(src), v + ": " + f + " is a Scene (t from 0 to 1, again and again)");
        // a loop with no seam: every turn of t is a whole one
        for (const m of src.matchAll(/(\d+(?:\.\d+)?)\s*\*\s*s\.t\b/g))
            ok(Number(m[1]) % 360 === 0 || Number.isInteger(Number(m[1])), v + ": " + f + " moves by whole turns (" + m[0] + ")");
        ok(!/QtQuick\.Effects/.test(src), v + ": " + f + " needs no effects module (any Qt 6)");
    }
    const mark = fs.readFileSync(path.join(dir, "Mark.qml"), "utf8");
    ok(mark.includes("sweepAngle: -320") && mark.includes("radiusX: 64 * mark.k"), v + ": the mark is drawn from its own geometry");
    ok(!mark.includes("preferredRendererType"), v + ": the mark draws on any Qt 6");

    const host = fs.readFileSync(path.join(dir, "Screensaver.qml"), "utf8");
    ok(host.includes("IdleMonitor") && host.includes("respectInhibitors: true"), v + ": it comes on idle, and waits for whatever keeps the screen awake");
    ok(host.includes("WlrLayer.Overlay") && host.includes("model: Quickshell.screens"), v + ": it covers every screen");
    ok(/opacity: root\.showing \? 1 : 0[\s\S]*Behavior on opacity/.test(host), v + ": it fades in and out");
    ok(host.includes('target: "screensaver"'), v + ": it can be started and stopped over IPC");

    ok(fs.readFileSync(path.join(base, "Plugins.js"), "utf8").includes('id: "screensaver"'), v + ": the plugin is registered");
    const pages = fs.readFileSync(path.join(base, "settings/center/Pages.js"), "utf8");
    ok(/"fastfetch", "screensaver"/.test(pages) && pages.includes('file: "Screensaver"'), v + ": its page is under Look");
}
console.log("screensaver: " + n + " ok");

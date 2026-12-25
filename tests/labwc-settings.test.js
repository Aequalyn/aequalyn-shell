// node tests/labwc-settings.test.js -- on labwc, a setting changed in Control Center must be
// the value that reaches settings.json. With the disk values written last, Border width,
// Corner radius and the input settings saved the old value back (as niri-settings.test.js).
const assert = require("assert");
const fs = require("fs");
const path = require("path");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const read = f => fs.readFileSync(path.join(__dirname, "..", "variants/labwc", f), "utf8");
const settings = read("settings/AequalynSettings.qml");

// the `labwc:` entry of _data(), as the expression it is, run on a stand-in root
const a = settings.indexOf("labwc: Object.assign(");
const b = settings.indexOf("power: {", a);
ok(a >= 0 && b > a, "the labwc section is put together with Object.assign");
const section = new Function("root", "return " + settings.slice(a + "labwc: ".length, b).trim().replace(/,$/, ""));
const f = settings.indexOf("function decorationWithoutBorder(");
const without = new Function("return " + settings.slice(f, settings.indexOf("\n    }", f) + 6))();

const OWNED = { gaps: "gapsIn", borderSize: "borderSize", rounding: "rounding", activeOpacity: "activeOpacity",
    inactiveOpacity: "inactiveOpacity", animationsEnabled: "animationsEnabled", kbLayout: "kbLayout",
    naturalScroll: "naturalScroll", tapToClick: "tapToClick", clickfingerBehavior: "clickfingerBehavior" };
const root = { decorationWithoutBorder: without, rawSettings: {}, labwcCfg: {} };
for (const k in OWNED) root[OWNED[k]] = "shell " + k;
const saved = (out, msg) => { for (const k in OWNED) ok(out[k] === "shell " + k, msg + ": " + k + " is " + out[k]); };
saved(section(root), "nothing on disk");

const disk = { borderSize: 2, rounding: 12, gaps: 8, kbLayout: "us", naturalScroll: true, titlebarLayout: "icon:close",
    contextMenu: [{ label: "x" }], windowDecoration: { "border.width": 7, "window.button.width": 30 } };
root.rawSettings = { labwc: disk };
root.labwcCfg = Object.assign({}, disk, { showTitle: false });
const out = section(root);
saved(out, "over the disk's");
ok(out.titlebarLayout === "icon:close" && out.contextMenu.length === 1 && out.showTitle === false, "what other pages keep there stays");
assert.deepStrictEqual(out.windowDecoration, { "window.button.width": 30 }, "the decoration without a width of its own"); n++;
ok(disk.windowDecoration["border.width"] === 7 && disk.borderSize === 2, "what was read is not changed in place");

// loading
const pick = (v, fallback) => (v === undefined || v === null) ? fallback : v;
const line = start => settings.split("\n").map(l => l.trim()).find(l => l.startsWith(start));
const load = (start, h, was) => { const r = { gapsIn: was, borderSize: was }; new Function("root", "h", "pick", line(start))(r, h, pick); return r; };
ok(load("root.gapsIn = ", { gaps: 3 }, 8).gapsIn === 3, "labwc keeps one gap, as gaps");
ok(load("root.gapsIn = ", { gapsIn: 4 }, 8).gapsIn === 4, "a file from before the labwc section");
ok(load("root.gapsIn = ", {}, 8).gapsIn === 8, "nothing stored");
const width = (h) => load("root.borderSize = ", h, 2).borderSize;
ok(width({ borderSize: 5 }) === 5 && width({ borderSize: 0 }) === 0 && width({}) === 2, "the border's width, also none");
ok(width(disk) === 7, "the width Window decoration kept is taken over");
ok(width({ borderSize: 2, windowDecoration: {} }) === 2, "a decoration without one");
ok(/root\.labwcCfg = d\.labwc \|\| \(\{\}\)/.test(settings), "a change from outside is read again");

// the pages: one Border width, bound to the setting
for (const page of ["Arrange", "WindowDecorations"])
    ok(/CcSlider \{ title: "Border width"; setting: "borderSize"/.test(read(`settings/center/pages/${page}.qml`)), page + " moves the same width");
ok(!read("settings/center/pages/WindowDecorations.qml").includes('"border.width"'), "and no page keeps another");

console.log("labwc-settings: " + n + " checks passed");

// node tests/niri-settings.test.js -- on niri, a setting changed in Control Center
// must be the value that reaches settings.json. The "niri" section is shared with
// the other niri tools (aequalyn-niri-look, aequalyn-niri-layout), so the shell
// writes its own keys over the section as it was on disk. With the disk values
// written last, the "Border width" (and Gaps, corners, opacity) sliders saved
// the old value back and niri never saw the change.
const assert = require("assert");
const fs = require("fs");
const path = require("path");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const read = f => fs.readFileSync(path.join(__dirname, "..", "variants/niri", f), "utf8");
const settings = read("settings/AequalynSettings.qml");

// The `niri:` entry of _data(), as the expression it is, run on a stand-in root.
const a = settings.indexOf("niri: Object.assign(");
ok(a >= 0, "the niri section is put together with Object.assign");
const b = settings.indexOf("power: {", a);
const niriSection = new Function("root", "return " + settings.slice(a + "niri: ".length, b).trim().replace(/,$/, ""));

// A root whose every property has a value of its own, so a key reading another
// key's property, or the disk value, shows up.
const OWNED = ["gaps", "borderSize", "borderOn", "rounding", "activeOpacity", "inactiveOpacity",
               "animationsEnabled", "alwaysCenterSingleColumn", "emptyWorkspaceAboveFirst",
               "centerFocusedColumn", "kbLayout", "kbOptions", "kbTrackLayout", "numlock", "keyboardRepeatDelay",
               "keyboardRepeatRate", "naturalScroll", "tapToClick", "clickfingerBehavior",
               "touchpadDwt", "touchpadDwtp", "touchpadDisabledExternal", "touchpadDrag", "touchpadDragLock",
               "touchpadAccelProfile", "touchpadAccelSpeed", "touchpadScrollMethod", "touchpadScrollFactor",
               "touchpadTapButtonMap", "touchpadLeftHanded", "touchpadMiddleEmulation",
               "mouseNaturalScroll", "mouseAccelProfile", "mouseAccelSpeed", "mouseScrollMethod",
               "mouseScrollButtonLock", "mouseLeftHanded", "mouseMiddleEmulation",
               "warpMouseToFocus", "focusFollowsMouse", "workspaceAutoBackAndForth", "overviewHotCorner"];
const root = {
    gapsIn: "gapsIn", borderSize: "borderSize", borderOn: "borderOn", rounding: "rounding",
    activeOpacity: "activeOpacity", inactiveOpacity: "inactiveOpacity",
    animationsEnabled: "animationsEnabled", layout: "layout", kbLayout: "kbLayout",
    alwaysCenterSingleColumn: "alwaysCenterSingleColumn", emptyWorkspaceAboveFirst: "emptyWorkspaceAboveFirst",
    centerFocusedColumn: "centerFocusedColumn", kbOptions: "kbOptions", kbTrackLayout: "kbTrackLayout", numlock: "numlock",
    keyboardRepeatDelay: "keyboardRepeatDelay", keyboardRepeatRate: "keyboardRepeatRate",
    naturalScroll: "naturalScroll", tapToClick: "tapToClick", clickfingerBehavior: "clickfingerBehavior",
    touchpadDwt: "touchpadDwt", touchpadDwtp: "touchpadDwtp", touchpadDisabledExternal: "touchpadDisabledExternal",
    touchpadDrag: "touchpadDrag", touchpadDragLock: "touchpadDragLock", touchpadAccelProfile: "touchpadAccelProfile",
    touchpadAccelSpeed: "touchpadAccelSpeed", touchpadScrollMethod: "touchpadScrollMethod",
    touchpadScrollFactor: "touchpadScrollFactor", touchpadTapButtonMap: "touchpadTapButtonMap",
    touchpadLeftHanded: "touchpadLeftHanded", touchpadMiddleEmulation: "touchpadMiddleEmulation",
    mouseNaturalScroll: "mouseNaturalScroll", mouseAccelProfile: "mouseAccelProfile",
    mouseAccelSpeed: "mouseAccelSpeed", mouseScrollMethod: "mouseScrollMethod",
    mouseScrollButtonLock: "mouseScrollButtonLock", mouseLeftHanded: "mouseLeftHanded",
    mouseMiddleEmulation: "mouseMiddleEmulation",
    warpMouseToFocus: "warpMouseToFocus", focusFollowsMouse: "focusFollowsMouse",
    workspaceAutoBackAndForth: "workspaceAutoBackAndForth", overviewHotCorner: "overviewHotCorner", rawSettings: {}
};
// no section yet: what is written is what the shell holds
let out = niriSection(root);
ok(OWNED.every(k => out[k] === (k === "gaps" ? root.gapsIn : root[k])),
   "a change made in the shell is saved: " + JSON.stringify(out));
ok(!("layout" in out),
   "the layout is aequalyn-niri-layout's to keep (a Hyprland layout name is not niri's)");

// the section on disk holds a change made here (stale) and the other tools' keys
root.rawSettings = { niri: { gaps: 5, borderSize: 2, layout: "centered", columnWidth: 0.5,
                             borderOn: true, focusRingWidth: 4, blurPasses: 3, shadowEnabled: false } };
out = niriSection(root);
ok(OWNED.every(k => out[k] === (k === "gaps" ? root.gapsIn : root[k])),
   "the shell's values win over the ones read from disk: " + JSON.stringify(out));
for (const k of ["layout", "columnWidth", "focusRingWidth", "blurPasses", "shadowEnabled"])
    ok(out[k] === root.rawSettings.niri[k], "kept from disk: " + k);
ok(root.rawSettings.niri.borderSize === 2, "the section as it was read is not changed in place");

// the pages that bind a slider to a shell property write keys the section saves
const arrange = read("settings/center/pages/Arrange.qml");
for (const [, setting] of arrange.matchAll(/CcSlider\s*\{[^}]*\bsetting:\s*"(\w+)"/g)) {
    const key = setting === "gapsIn" ? "gaps" : setting;
    ok(OWNED.includes(key), `Arranging windows: "${setting}" is saved as niri.${key}`);
}

// loading: niri keeps one gap, as "gaps"
const gaps = settings.split("\n").map(l => l.trim()).find(l => l.startsWith("root.gapsIn = pick("));
ok(!!gaps, "loading sets the gaps from the section");
const pick = (v, fallback) => (v === undefined || v === null) ? fallback : v;
const readGaps = new Function("root", "h", "pick", "return " + gaps);
ok(readGaps({ gapsIn: 8 }, { gaps: 3 }, pick) === 3, "niri's gaps is shown");
ok(readGaps({ gapsIn: 8 }, { gapsIn: 4 }, pick) === 4, "a file from before the niri section: its inner gap");
ok(readGaps({ gapsIn: 8 }, {}, pick) === 8, "nothing stored: what the shell had");

// The keybinds page lists a bind written by aequalyn-niri-binds (the shape of
// keys.kdl: the bind on its own line in a binds block) as the person's own.
const NiriBinds = require("./jsload")("variants/niri/plugins/keybinds/js/NiriBinds.js");
const written = '// Aequalyn user binds (aequalyn-niri-binds)\nbinds {\n    Mod+T { spawn-sh "kitty"; }\n}\n';
const mine = NiriBinds.catalog("", written).binds;
ok(mine.length === 1 && mine[0].keys === "Mod+T" && mine[0].action === 'spawn-sh "kitty"',
   "a bind from aequalyn-niri-binds is listed: " + JSON.stringify(mine));
ok(mine.length === 1 && mine[0].source === "Yours", "and as the person's own");
const overrides = NiriBinds.catalog('binds {\n    Mod+T { spawn-sh "other-terminal"; }\n}\n', written).binds;
ok(overrides.length === 1 && overrides[0].action === 'spawn-sh "kitty"',
   "and takes the place of the generated bind on the same keys");

console.log("niri-settings: " + n + " checks passed");

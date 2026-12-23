// The window an update or an install prints in wears the panels' look when asked to
// (Control Center -> Panels, "Updates and installs"), in every desktop.
const fs = require("fs"), path = require("path"), assert = require("assert");
let n = 0;
const ok = (c, m) => { assert.ok(c, m); n++; };
const read = (v, f) => fs.readFileSync(path.join(__dirname, "..", "variants", v, f), "utf8");
for (const v of ["hyprland", "niri", "labwc"]) {
    const s = read(v, "settings/AequalynSettings.qml"), t = read(v, "plugins/store/LiveTask.qml"), p = read(v, "settings/center/pages/Panels.qml");
    ok(/panelFamilies: \[[^\]]*"live"/.test(s), v + ": a kind of panel of its own");
    ok(s.includes("livePanelLook: root.livePanelLook") && s.includes("root.livePanelLook = d.livePanelLook !== false"), v + ": the choice is saved, on when never made");
    ok(t.includes('panelStyle("live")') && /PanelBody \{[\s\S]{0,120}visible: task\.wearing/.test(t), v + ": painted as the panels are, only while it follows them");
    ok(/code > 0[\s\S]{0,160}borderColor: String\(task\.c_red\)/.test(t), v + ": a failed run stays red in any look");
    const layer = (t.match(/WlrLayershell\.namespace: "([^"]+)"/) || [])[1];
    ok(layer && !/^(aequalyn|quickshell)-/.test(layer), v + ": no compositor blur past its shape");
    ok(p.includes('{ key: "live",') && p.includes('setting: "livePanelLook"'), v + ": both are on the Panels page");
}
console.log("live window: " + n + " checks passed");

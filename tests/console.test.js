// The gaming session's console: on only in that session, alone there with what it opens,
// driven by the keys the controller types, and the games it starts kept to two slots.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const base = path.join(__dirname, "..", "variants/hyprland");
const read = f => fs.readFileSync(path.join(base, f), "utf8");

const pm = read("PluginManager.qml");
ok(pm.includes('Quickshell.env("AEQUALYN_GAMING") === "1"') && pm.includes('aequalyn/gaming"'), "the session says so, and its marker has the last word");
ok(/enabledIds: pm\.gaming \? pm\.gamingIds/.test(pm), "in that session only the console's set is on");
ok(/wanted: !userLoader\.clash && !pm\.gaming/.test(pm), "no Store plugin runs there");
const ids = /gamingIds: \[([^\]]+)\]/.exec(pm)[1];
for (const id of ["console", "settings", "store", "atelier", "notifications"]) ok(ids.includes('"' + id + '"'), "on there: " + id);
for (const id of ["bar", "docks", "appLauncher"]) ok(!ids.includes('"' + id + '"'), "off there: " + id);
ok(read("Plugins.js").includes('{ id: "console",') , "the console is a plugin");
const known = new Set([...read("Plugins.js").matchAll(/id: "([a-zA-Z]+)"/g)].map(m => m[1]));
for (const id of JSON.parse("[" + ids + "]")) ok(known.has(id), "a plugin of the shell: " + id);

const host = read("plugins/console/Console.qml");
ok(host.includes('target: "console"') && /function show\(\)/.test(host) && /function hide\(\)/.test(host) && /function toggle\(\)/.test(host),
   "the Guide button can open and close it");
ok(/function hide\(\) \{\s*if \(root\.playing === 0\) return/.test(host) && host.includes('"resume"'),
   "closing it goes back to the game shown last, and with none it stays");
ok(host.includes("console-open") && host.includes("root.onGame ?"), "the controller types keys unless a game has the screen");
ok(host.includes("root.playing >= 2"), "a third game waits for a free slot");
for (const page of ["bluetooth", "wifi", "sound", "screens"]) {
    ok(host.includes('"page", "' + page + '"'), "settings open the control center's " + page + " page");
    ok(read("settings/center/Pages.js").includes('"' + page + '"'), "that page exists: " + page);
}
ok(host.includes('"atelier", "open", "themes"') && host.includes('"atelier", "open", "wallpapers"'), "themes and wallpapers from the atelier");
ok(host.includes("WlrKeyboardFocus.Exclusive") && host.includes("ExclusionMode.Ignore"), "full screen, with the keyboard");

const view = read("plugins/console/ConsoleView.qml");
ok(!/import Quickshell/.test(view), "what it shows is plain QtQuick (previews render it)");
for (const k of ["Key_PageDown", "Key_PageUp", "Key_Escape", "Key_X", "onReturnPressed"]) ok(view.includes(k), "the controller's key " + k);
ok(view.includes("signal play(") && view.includes("signal closeSlot(") && view.includes("signal back()"), "it asks; the host does");
console.log("console: " + n + " ok");

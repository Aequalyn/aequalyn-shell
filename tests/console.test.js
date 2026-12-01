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
ok(/enabledIds: pm\.gaming && !pm\.consoleFailed \? pm\.gamingIds/.test(pm), "in that session only the console's set is on");
ok(/if \(pm\.gaming && id === "console"\) \{\s*pm\.consoleFailed = true/.test(pm), "a console that cannot load leaves the desktop, not an empty screen");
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
// what is in use: the controller, or a keyboard and a mouse
ok(view.includes("property bool pad") && view.includes('["Y", "Keyboard"]') && view.includes('["Super + Tab", "Console"]'),
   "the hints are the controller's buttons or the keyboard's keys, as the one in use");
ok(/Row \{\s*spacing: 26\s*Repeater \{\s*model: view\.pad/.test(view), "hints that change sit in a plain Row (a layout rebuilt mid-pass crashes Qt)");
ok(/onPositionChanged: \(m\) => \{[\s\S]*?Math\.abs\(m\.x - lastX\) > 3/.test(view), "only a mouse that really moves counts");
ok(host.includes('/^(pad|keys) ([0-9.]+)/') && host.includes("Date.now() - root.padAt > 700"),
   "a key with no press of the controller just before it came from a keyboard");
ok(host.includes('"osk", "toggle"') && host.includes("stay: true"), "the keyboard can be opened without a controller, over the console");

// the on-screen keyboard
ok(ids.includes('"osk"') && read("Plugins.js").includes('{ id: "osk",'), "the on-screen keyboard is on in the gaming session");
const osk = read("plugins/osk/Osk.qml");
ok(osk.includes("WlrKeyboardFocus.None"), "it never takes the keyboard, so it types into what has it");
ok(osk.includes('osk.json') && osk.includes("watchChanges: true"), "it shows what the pad says");
ok(osk.includes('"osk press " + row + " " + col') && osk.includes('exec 3<>"$1"'), "a click goes back to the pad without ever waiting");
ok(osk.includes('target: "osk"'), "it can be opened over IPC");
const oskView = read("plugins/osk/OskView.qml");
ok(!/import Quickshell/.test(oskView) && oskView.includes("signal pressed(int row, int col)"), "what it shows is plain QtQuick");
ok(oskView.includes('"[shift]"') && oskView.includes('"[symbols]"'), "Shift and the symbols show when they are on");
console.log("console: " + n + " ok");

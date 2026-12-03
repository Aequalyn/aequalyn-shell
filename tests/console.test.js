// The gaming session's console: on only in that session, alone there with what it opens,
// driven by the keys the controller types, and the games it starts kept to five slots.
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
ok(/function hide\(\) \{\s*if \(root\.playing === 0\) \{[\s\S]*?root\.fullNow\.length > 0[\s\S]*?return\s*\}/.test(host) && host.includes('"resume"'),
   "closing it goes back to the game shown last (one started from Steam too), and with none it stays");
// a game's end brings the console back, whoever started the game
ok(host.includes("running: root.shown || root.hidForGame"), "the check goes on while a game it stepped aside for runs");
ok(!/root\.mark\(\)/.test(host), "no call to a function that does not exist");
ok(host.includes('cls === "steam"') && host.includes("c.workspace.id !== ws.id"),
   "Steam's own window is no game, and only the workspace on screen counts");
ok(/underGames === null\) root\.underGames = full/.test(host), "Guide over a running game keeps the console up");
ok(host.includes("WlrLayer.Overlay"), "the console is on the layer that shows over a full-screen game");
ok(host.includes("function say(text: string)"), "aequalyn-game can say a game did not start");
ok(host.includes("console-open") && host.includes("const open = !root.onGame && root.hasKeys"), "the controller types keys only while the console has the keyboard, never when a game has the screen");
ok(host.includes("console-up") && host.includes("function focus(): void { root.takeKeys() }"), "a window on another screen keeps the keyboard; the controller takes it back");
ok(host.includes("root.playing >= root.maxPlaying") && host.includes("readonly property int maxPlaying: 5"), "a sixth game waits for a free slot");
ok(host.includes('action: "split"') && host.includes('"screen", "--split", root.split ? "on" : "off"'), "the apps can go to the other screen");
ok(host.includes("readonly property bool appsApart: root.split && !root.mirror && Quickshell.screens.length > 1"), "only with two screens or more, not mirrored");
ok(/root\.appMode && root\.appsApart\) \{[\s\S]*?appWins > 0[\s\S]*?"resume"\][\s\S]*?root\.show\(\)/.test(host),
   "apart, the console stays aside while an app is open there, then goes back to the game or comes back");
ok(host.includes('"window", "focus", String(a.address)') && host.includes('"window", "close", String(a.address)'), "the apps open are shown and closed from the Playing tab");
for (const page of ["bluetooth", "wifi", "sound", "screens"]) {
    ok(host.includes('"page", "' + page + '"'), "settings open the control center's " + page + " page");
    ok(read("settings/center/Pages.js").includes('"' + page + '"'), "that page exists: " + page);
}
ok(/name: "Terminal",[\s\S]*?window: true,[\s\S]*?xdg-terminal-exec/.test(host), "settings open a terminal, a window");
ok(/if \(s\.window\) \{ root\.openBeside\(s\); return \}/.test(host) && host.includes("WlrLayer.Bottom") && host.includes("aequalyn-console-terminal"), "the terminal floats in the Settings tab, over the console a layer down");
ok(host.includes("function placeTerminal") && read("plugins/console/ConsoleView.qml").includes("function terminalArea()"), "it is put exactly over the panel drawn for it");
ok(/slot && slot\.handsOver\) \{ root\.emptyLooks = 0; return \}/.test(host) && /let ws = \{\}/.test(host),
   "a launcher that hands itself over keeps the console away while its screen is bare");
ok(host.includes('"atelier", "open", "themes"') && host.includes('"atelier", "open", "wallpapers"'), "themes and wallpapers from the atelier");
ok(host.includes("WlrKeyboardFocus.OnDemand") && !host.includes("WlrKeyboardFocus.Exclusive") && host.includes("ExclusionMode.Ignore"), "full screen, with the keyboard on demand (shared with the other screens' windows)");
ok(/id: slotList[\s\S]*?clip: true/.test(read("plugins/console/ConsoleView.qml")) && read("plugins/console/ConsoleView.qml").includes("function focusTab()"), "the slots scroll inside the page, and the tab shown's list has the keys");

const view = read("plugins/console/ConsoleView.qml");
ok(!/import Quickshell/.test(view), "what it shows is plain QtQuick (previews render it)");
for (const k of ["Key_PageDown", "Key_PageUp", "Key_Escape", "Key_X", "onReturnPressed"]) ok(view.includes(k), "the controller's key " + k);
ok(view.includes("signal play(") && view.includes("signal closeSlot(") && view.includes("signal back()"), "it asks; the host does");
// what is in use: the controller, or a keyboard and a mouse
ok(view.includes("property bool pad") && view.includes('[view.btn("keyboard"), "Keyboard"]') && view.includes('["Super + Tab", "Console"]'),
   "the hints are the controller's buttons or the keyboard's keys, as the one in use");
ok(/Row \{\s*spacing: 26\s*Repeater \{\s*model: \{[\s\S]*?if \(!view\.pad\)/.test(view), "hints that change sit in a plain Row (a layout rebuilt mid-pass crashes Qt)");
ok(/onPositionChanged: \(m\) => \{[\s\S]*?Math\.abs\(m\.x - lastX\) > 3/.test(view), "only a mouse that really moves counts");
ok(host.includes('/^(pad|keys) ([0-9.]+)/') && host.includes("Date.now() - root.padAt > 700"),
   "a key with no press of the controller just before it came from a keyboard");
ok(host.includes('"osk", "toggle"') && !/root\.shown = false\s*\n\s*Quickshell\.execDetached\(s\.run\)/.test(host),
   "the keyboard (and every setting) opens over the console, which stays underneath");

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
ok(osk.includes("Hyprland.focusedMonitor") && !osk.includes("screen: Quickshell.screens.length ? Quickshell.screens[0]"), "it shows on the screen with the keyboard, the app's");
ok(view.includes('["1", "2", "3", "4", "5"].map(n => ({ slot: n }))') && view.includes("view.openApps.slice(0, 5)"), "the Playing tab: five slots, then the apps open");
console.log("console: " + n + " ok");

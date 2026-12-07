// The live install panel: a command's output as a terminal shows it, its questions answered
// from the panel, and every install and removal of the Store and the choosers going through it.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const root = path.join(__dirname, "..");
for (const v of ["hyprland", "niri", "labwc"]) {
    const dir = path.join(root, "variants", v, "plugins");
    const read = f => fs.readFileSync(path.join(dir, f), "utf8");
    const src = read("store/LiveText.js").replace(".pragma library", "");
    const L = new Function(src + "; return { create, feed, all, asksSecret, quote };")();

    let s = L.create();
    L.feed(s, "\x1b[1;32m::\x1b[0m Synchronizing\n core  10%\r core 100%\n");
    ok(JSON.stringify(L.all(s)) === JSON.stringify([":: Synchronizing", " core 100%"]),
       v + ": colour codes go and a redrawn progress line keeps its last state");
    L.feed(s, "half a code \x1b[3"); L.feed(s, "2mdone\x1b[0m\n");
    ok(L.all(s)[2] === "half a code done", v + ": a code split across two reads is still left out");
    L.feed(s, "[sudo] password for me: ");
    ok(L.asksSecret(s), v + ": a password prompt hides what is typed");
    L.feed(s, "\nProceed with installation? [Y/n] ");
    ok(!L.asksSecret(s), v + ": a question is answered in the open");
    ok(L.quote("it's") === "'it'\\''s'", v + ": words are quoted for sh");

    const task = read("store/LiveTask.qml");
    ok(task.includes('["script", "-qefc", tr.command, "/dev/null"]'), v + ": the command runs in a pseudo-terminal");
    ok(task.includes("stdinEnabled: true") && task.includes("proc.write(text"), v + ": what is typed goes to the command");
    ok(task.includes('splitMarker: ""'), v + ": output is shown as it comes, not line by line");
    ok(task.includes('"Try again"') && task.includes('"Open in a terminal"') && task.includes('"Copy the log"'),
       v + ": a failure can be tried again, opened in a terminal or copied");
    ok(task.includes("WlrKeyboardFocus.OnDemand"), v + ": the panel never takes the keyboard unasked");
    ok(task.includes("model: task.tasks") && task.includes("Accessible.PageTab"), v + ": every run has its own tab");
    ok(task.includes('function laneOf(cmd)') && task.includes("function pump()"), v + ": runs of one package manager take turns");
    ok(task.includes('task.size === "small"') && task.includes('task.size === "large"'), v + ": the panel can be made small and large again");

    const store = read("store/Store.qml");
    ok(store.includes("LiveTask { id: liveTask"), v + ": the Store has the panel");
    ok(/function inTerminal\(cmd, label\) \{\s*liveTask\.run\(/.test(store),
       v + ": what used to open a terminal runs in the panel, beside whatever else runs");
    ok(/function gatePkg\(op, id\) \{[\s\S]*?liveTask\.run\(/.test(store) && store.includes("exec-root --stream --as store"),
       v + ": a package through the root gate shows in the panel too, as pacman prints it");
    ok(!store.includes("anyBusy"), v + ": one install never greys out the others");
    ok(store.includes("function live(label: string, script: string)"), v + ": the choosers can send a step to the panel");
    ok(!/kitty sh -c/.test(store), v + ": nothing installs in a separate terminal any more");

    const options = read("installMenu/InstallOptions.js");
    ok(options.includes('["qs", "ipc", "call", "store", "live", "Setting up", script]'), v + ": a chooser's setup step runs in the panel");
    const menu = read("installMenu/InstallMenu.qml");
    ok(menu.includes('cmd[0] === "qs" ? cmd') && menu.includes('"store", "live", label'),
       v + ": a chooser's other commands (an agent's install, its removal) run in the panel");
}
console.log("live task: " + n + " ok");

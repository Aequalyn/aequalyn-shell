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
    const L = new Function(src + "; return { create, feed, all, fresh, latest, asksSecret, quote };")();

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

    // a build prints for an hour: only what is new is added, and what can't be shown isn't kept
    s = L.create();
    L.feed(s, "a\nb\n");
    ok(L.fresh(s, 1).join() === "b" && L.fresh(s, 2).length === 0, v + ": only the new lines are added to the log");
    for (let i = 0; i < 4000; i++) L.feed(s, "line " + i + "\n");
    ok(s.lines.length === 3000 && s.total === 4002 && L.fresh(s, 4000).length === 2, v + ": the oldest lines go, the count goes on");
    L.feed(s, "x".repeat(50000));
    ok(s.cur.length === 2000, v + ": an endless line is cut");
    ok(L.latest("y\n".repeat(1000000)).length <= 200000, v + ": a flood of output keeps its end only");
    const t0 = Date.now(); s = L.create();
    for (let i = 0; i < 200; i++) L.feed(s, ("[ 12%] Building CXX object src/CMakeFiles/app.dir/file.cpp.o\n").repeat(200));
    ok(Date.now() - t0 < 1500, v + ": forty thousand lines are read in well under a second or so: " + (Date.now() - t0));

    const runner = fs.readFileSync(path.join(root, "tools/live/aequalyn-live-run"), "utf8");
    const runs = read("store/LiveRuns.qml"), view = read("store/LiveView.qml");
    const task = read("store/LiveTask.qml") + runs + view;
    ok(runner.includes('script -qefc "$1" /dev/null'), v + ": the command runs in a pseudo-terminal");
    ok(runner.includes("setsid -f") && runs.includes('"list"') && runs.includes(".attach()"), v + ": it outlives a restart of the shell, which finds it again");
    ok(runner.includes("MemoryMax=") && runs.includes("AequalynSettings.taskMemory"), v + ": it has a memory limit of its own, as chosen");
    ok(runs.includes('aequalyn-update\\b/.test(tr.command) ? "none"'), v + ": the update, which starts the new desktop, has none");
    const up = fs.readFileSync(path.join(root, "variants", v, "settings/center/pages/Updates.qml"), "utf8");
    ok(up.includes("LiveView {") && up.includes('setting: "taskMemory"'), v + ": the Control Center shows the update's terminal and the limit");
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

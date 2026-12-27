// Updates: the system packages. What is chosen, counted and announced, and what each source says,
// run from UpdatesService.qml's own code.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const files = ["settings/center/UpdatesService.qml", "settings/center/pages/Updates.qml", "plugins/store/LiveRuns.qml"];
const read = (v, f) => fs.readFileSync(path.join(root, "variants", v, f), "utf8");

for (const f of files) for (const v of ["niri", "labwc"]) ok(read(v, f) === read("hyprland", f), v + ": the same " + f);

const [svcText, page, runs] = files.map(f => read("hyprland", f));
// a function of the service, by its name
function lift(name) {
    const i = svcText.indexOf("    function " + name + "("), j = svcText.indexOf("\n    }", i);
    const one = svcText.slice(i, svcText.indexOf("\n", i));
    return /\}\s*$/.test(one) ? one : svcText.slice(i, j + 6);
}
const sent = [];
const svc = { pkgCommand: "aequalyn-pkg-updates", state: "same", pkgState: "done", told: [], pkg: {}, pkgAvailable: [], caps: { combinedArch: true },
              answered: true, looking: true };
const env = { svc, Tr: { t: (s, a) => (a || []).reduce((x, y, i) => x.replace("%" + (i + 1), y), s) }, AequalynSettings: { updateNotify: true },
              Quickshell: { shellDir: "/shell", execDetached: a => sent.push(a) } };
for (const f of ["countOf", "errorOf", "counted", "sourceOf", "labelOf", "tell"])
    svc[f] = new Function(...Object.keys(env), "return (" + lift(f).trim() + ")")(...Object.values(env));

ok(svc.counted(1) === "1 update" && svc.counted(3) === "3 updates", "one update is not '1 updates'");
ok(svc.sourceOf("aequalyn-pkg-updates update snap") === "snap" && svc.sourceOf("aequalyn-update") === "", "a run knows its source");

// each look: what waits -> whether it says something
function look(avail, more) {
    Object.assign(svc, { looking: true, pkgAvailable: avail, pkgState: "done", pkg: {} }, more);
    for (const k of avail) svc.pkg[k] = { count: 2, items: [], error: "" };
    const had = sent.length;
    svc.tell();
    return sent.length > had;
}
ok(look(["arch"]), "something new is told");
ok(sent[0].join(" ").includes("Arch + AUR: 2 updates"), "with its source and how many");
ok(!look(["arch"]), "and not again while it waits");
ok(!look([], { pkgState: "failed" }) && !look(["arch"]), "a look without network is not the end of it");
ok(!look([]) && look(["arch"]), "once updated, the next ones are told again");
ok(look(["arch", "flatpak"]), "another source with updates is told");
svc.told = []; env.AequalynSettings.updateNotify = false;
ok(!look(["arch"]), "nothing is said while they are off");

ok(/running: AequalynSettings\.updateNotify\n/.test(svcText), "and nothing is looked for in the background then");
ok(/property double checkedAt/.test(svcText), "a time in milliseconds doesn't fit an int");
ok(/aequalyn-pkg-updates update arch\\b\|/.test(runs), "the system's upgrade is never stopped for its memory");
ok(page.includes("Terminal { run: page.pkgRun }") && page.includes("page.pkgRun !== null) && page"), "the page shows its run, where the password goes");
console.log("ok: " + n + " package update checks");

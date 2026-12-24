// A Store plugin that was updated is loaded from a new address: Qt keeps every file it has read,
// by its address, and went on running the old code until the shell restarted.
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process"), assert = require("assert");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqplug"));
const run = path.join(tmp, "run"), store = path.join(tmp, "plugins"), dir = path.join(store, "demo");
fs.mkdirSync(run);
function install(version, text) {
    fs.rmSync(dir, { recursive: true, force: true });
    fs.mkdirSync(dir, { recursive: true });
    fs.writeFileSync(path.join(dir, "plugin.json"), JSON.stringify({ id: "demo", entry: "Main.qml", widget: "Mark.qml", group: "screen", version }));
    fs.writeFileSync(path.join(dir, "Main.qml"), "Item {}");
    fs.writeFileSync(path.join(dir, "Mark.qml"), "Item {}");
    fs.writeFileSync(path.join(dir, "Part.qml"), text);
}
const roots = path.join(__dirname, "..", "variants");
for (const v of fs.readdirSync(roots)) {
    const qml = fs.readFileSync(path.join(roots, v, "settings", "UserPlugins.qml"), "utf8");
    const code = eval("`" + qml.split('"python3", "-c", `')[1].split("`, root.dir]")[0] + "`");
    const scan = (env) => JSON.parse(cp.execFileSync("python3", ["-c", code, store], { env: Object.assign({ PATH: process.env.PATH }, env) }))[0];
    const file = (u) => fs.realpathSync(new URL(u).pathname);
    install("1", "Item {}");
    const a = scan({ XDG_RUNTIME_DIR: run }), again = scan({ XDG_RUNTIME_DIR: run });
    assert.deepStrictEqual(again, a, v + ": nothing changed, nothing is loaded again");
    assert.strictEqual(file(a.source), fs.realpathSync(path.join(dir, "Main.qml")));
    assert.strictEqual(path.dirname(a.source), path.dirname(a.widget), v + ": both halves share their singletons");
    install("1", "Item { }");       // one file of it, and not the version
    const b = scan({ XDG_RUNTIME_DIR: run });
    assert.notStrictEqual(b.source, a.source, v + ": new code, new address");
    assert.strictEqual(file(b.source), fs.realpathSync(path.join(dir, "Main.qml")));
    // nowhere to keep the links: loaded from its folder, as before
    assert.strictEqual(new URL(scan({}).source).pathname, path.join(dir, "Main.qml"));
}
fs.rmSync(tmp, { recursive: true });
console.log("ok");

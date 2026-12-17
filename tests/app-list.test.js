// node tests/app-list.test.js -- the shared app list: Exec parsing, snap names, search
// order, and that nothing binds to Quickshell's own list (that froze the shell for many
// seconds with a few hundred apps installed, see settings/AppEntries.qml).
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const load = require("./jsload.js");

const root = path.join(__dirname, "..", "variants");
let n = 0;
const eq = (a, b, msg) => { assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b, msg); n++; };
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const L = load(path.join(root, "hyprland/settings/AppList.js"));

eq(L.argv("kitty"), ["kitty"], "one word");
eq(L.argv('env A=1 /var/lib/snapd/snap/bin/foo %U'), ["env", "A=1", "/var/lib/snapd/snap/bin/foo"], "field codes dropped");
eq(L.argv('"/opt/My App/run" --name "a \\"b\\"" 100%%'), ["/opt/My App/run", "--name", 'a "b"', "100%"], "quotes, escapes, %%");
eq(L.argv('sh -c ""'), ["sh", "-c", ""], "an empty argument stays");

eq(L.aliases("firefox_firefox"), ["firefox", "firefox.firefox"], "a snap whose app has its name");
eq(L.aliases("libreoffice_writer.desktop"), ["libreoffice", "writer", "libreoffice.writer"], "a snap with several apps");
eq(L.aliases("org.gnome.Nautilus"), [], "not a snap");

const mk = (id, name, more) => L.row(Object.assign({ id, name, command: [id] }, more));
const rows = L.merge([[mk("b", "Beta"), mk("a", "alpha"), mk("t", "Aterm", { runInTerminal: true })],
                      [mk("x", "ALPHA"), mk("h", "Hidden", { noDisplay: true }), mk("g", "Gamma", { keywords: ["beta"] })]]);
eq(rows.map(r => r.id), ["a", "b", "g", "t"], "one per name, hidden left out, terminal programs last");
eq(L.find(rows, " BETA ").map(r => r.id), ["b", "g"], "names that start with the words first, then the rest");
eq(L.find(rows, "a").map(r => r.id), ["a", "b", "g", "t"], "a terminal program stays last even when its name starts with the words");
ok(L.find(rows, "") === rows, "no words: the list as it is");

const scanned = L.parseScan("foo_foo\tName\tFoo\nfoo_foo\tType\tApplication\nfoo_foo\tExec\tenv X=1 foo %F\nfoo_foo\tExec\tother\n"
    + "bar\tName\tBar\nbar\tType\tLink\nbar\tExec\tbar\n");
eq(scanned.map(r => [r.id, r.command]), [["foo_foo", ["env", "X=1", "foo"]]], "scan: applications only, first value of a key");

function files(dir) {
    return fs.readdirSync(dir, { withFileTypes: true }).flatMap(e => e.isDirectory() ? files(path.join(dir, e.name)) : [path.join(dir, e.name)]);
}
for (const v of ["hyprland", "niri", "labwc"]) {
    ok(/singleton AppEntries /.test(fs.readFileSync(path.join(root, v, "settings/qmldir"), "utf8")), `${v}: AppEntries registered`);
    for (const f of ["settings/AppList.js", "settings/AppEntries.qml", "plugins/docks/AppIcon.qml"])
        ok(fs.readFileSync(path.join(root, v, f), "utf8") === fs.readFileSync(path.join(root, "hyprland", f), "utf8"), `${v}: same ${f}`);
    for (const f of files(path.join(root, v)).filter(f => /\.qml$/.test(f) && !/AppEntries\.qml$|altscape/.test(f)))
        ok(!/DesktopEntries\.applications\b/.test(fs.readFileSync(f, "utf8").replace(/^\s*\/\/.*$/gm, "")),
           `${path.relative(root, f)}: use AppEntries, not DesktopEntries.applications`);
}
console.log(`app-list: ${n} checks passed`);

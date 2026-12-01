// dev/build.sh and the shared theme: an install from before the shared file keeps the theme
// its user picked (not the default), a fresh one starts from basalt, and one that has the
// shared file keeps it.
const assert = require("assert");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const build = path.join(__dirname, "..", "dev/build.sh");
function home(files) {
    const h = fs.mkdtempSync(path.join(os.tmpdir(), "aq-build-"));
    for (const [rel, text] of Object.entries(files)) {
        const f = path.join(h, ".config", rel);
        fs.mkdirSync(path.dirname(f), { recursive: true });
        if (text.startsWith("->")) fs.symlinkSync(text.slice(2), f); else fs.writeFileSync(f, text);
    }
    return h;
}
function run(h, variant, dest, canonical) {
    const env = Object.assign({}, process.env, { HOME: h, XDG_CONFIG_HOME: path.join(h, ".config") });
    if (canonical) env.AEQUALYN_CANONICAL_DEST = path.join(h, ".config", canonical);
    execFileSync("bash", [build, variant].concat(dest ? [path.join(h, ".config", dest)] : []), { env, stdio: "ignore" });
}
const shared = h => fs.readFileSync(path.join(h, ".config/aequalyn/theme.conf"), "utf8").trim();

let h = home({ "quickshell/theme.conf": "theme:nord\n" });
run(h, "hyprland", "quickshell.new", "quickshell");
ok(shared(h) === "theme:nord", "an update (built aside, then swapped) keeps the theme picked before");
ok(fs.readlinkSync(path.join(h, ".config/quickshell.new/theme.conf")) === "../aequalyn/theme.conf", "the shell reads the shared file");
fs.rmSync(h, { recursive: true });

h = home({ "quickshell/theme.conf": "wallpaper\n", "quickshell-niri/theme.conf": "theme:other\n" });
run(h, "niri");
ok(shared(h) === "wallpaper", "the Hyprland shell's choice comes first, as the others were seeded from it");
fs.rmSync(h, { recursive: true });

h = home({ "quickshell-labwc/theme.conf": "theme:moss\n" });
run(h, "labwc");
ok(shared(h) === "theme:moss", "without it, the shell's own choice");
fs.rmSync(h, { recursive: true });

h = home({});
run(h, "labwc");
ok(shared(h) === "theme:basalt", "a fresh install starts from basalt");
fs.rmSync(h, { recursive: true });

h = home({ "aequalyn/theme.conf": "theme:keep\n", "quickshell/theme.conf": "->../aequalyn/theme.conf" });
run(h, "hyprland");
ok(shared(h) === "theme:keep", "a shared file is kept as it is");
fs.rmSync(h, { recursive: true });
console.log("build shared theme: " + n + " ok");

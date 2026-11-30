// node tests/variants.test.js -- the two variants are standalone trees.
// No patch generator, no compositor code in common/, and no Hyprland API in
// the niri tree (or niri API in the Hyprland tree).
const assert = require("assert");
const fs = require("fs");
const path = require("path");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const exists = f => fs.existsSync(path.join(root, f));

const variants = ["hyprland", "niri", "labwc"];
for (const v of variants) {
    const base = `variants/${v}`;
    ok(exists(`${base}/shell.qml`), `${v}: shell.qml`);
    ok(exists(`${base}/theme-contract.json`), `${v}: theme contract`);
    ok(exists(`${base}/manifests/variant.json`), `${v}: variant manifest`);
    const contract = JSON.parse(read(`${base}/theme-contract.json`));
    ok(contract.variant === v, `${v}: contract names the right variant`);
    ok(contract.accepts && contract.fallbacks && contract.generates && contract.validator,
       `${v}: contract has accepts/fallbacks/generates/validator`);
    const manifest = JSON.parse(read(`${base}/manifests/variant.json`));
    ok(manifest.id === v && manifest.configDir && manifest.sessionEntry,
       `${v}: manifest declares its config dir and session entry`);
    ok(fs.existsSync(path.join(root, base, "assets")), `${v}: assets available at config root`);
}

ok(!exists("variants/niri/patch.py"), "no patch generator in the niri tree");
ok(!exists("variants/labwc/patch.py"), "no patch generator in the labwc tree");
ok(fs.readdirSync(path.join(root, "dev")).every(f => !f.includes("patch")), "dev/ has no patch step");

// Only executable lines matter: comments explaining a port, and test fixtures
// that fake a command, are not code reaching the compositor.
const forbidden = {
    niri: ["hyprctl", "Quickshell.Hyprland", "HYPRLAND_INSTANCE_SIGNATURE", ".config/hypr/"],
    hyprland: ["niri msg", "$NIRI_SOCKET", "NiriService", ".config/niri/"],
    labwc: []
};
function codeLines(dir, names) {
    const out = [];
    function walk(p) {
        for (const e of fs.readdirSync(p, { withFileTypes: true })) {
            if (e.name === ".git" || e.name === "tests" || e.name === "node_modules") continue;
            const full = path.join(p, e.name);
            if (e.isDirectory()) { walk(full); continue; }
            if (!names.some(x => e.name.endsWith(x))) continue;
            for (const line of fs.readFileSync(full, "utf8").split("\n")) {
                const s = line.trim();
                if (s.startsWith("//") || s.startsWith("#") || s.startsWith("*") || s.startsWith("/*")) continue;
                out.push({ file: path.relative(root, full), line });
            }
        }
    }
    walk(path.join(root, dir));
    return out;
}
for (const v of variants) {
    const lines = codeLines(`variants/${v}`, [".qml", ".js"]);
    for (const symbol of forbidden[v]) {
        const hit = lines.find(x => x.line.includes(symbol));
        ok(!hit, `${v}: no ${symbol} (${hit ? hit.file : ""})`);
    }
}
const common = codeLines("common", [".qml", ".js"]);
for (const symbol of ["hyprctl", "niri msg", "Quickshell.Hyprland", "NiriService"]) {
    ok(!common.find(x => x.line.includes(symbol)), `common/: no ${symbol}`);
}

console.log(`variants: ${n} checks passed`);

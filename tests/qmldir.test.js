// A folder with a qmldir: Quickshell knows only the files it lists, so a type used by its
// neighbour and not listed is "not a type", and the whole plugin does not load.
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..", "variants");
let bad = 0, folders = 0;
function walk(dir) {
    const names = fs.readdirSync(dir, { withFileTypes: true });
    for (const n of names) if (n.isDirectory()) walk(path.join(dir, n.name));
    if (!names.some(n => n.name === "qmldir")) return;
    folders++;
    const listed = new Set([...fs.readFileSync(path.join(dir, "qmldir"), "utf8").matchAll(/^\s*(?:singleton\s+)?([A-Z]\w*)\s/gm)].map(m => m[1]));
    const files = names.map(n => n.name).filter(n => n.endsWith(".qml"));
    const missing = files.map(f => f.slice(0, -4)).filter(t => /^[A-Z]/.test(t) && !listed.has(t));
    for (const f of files) {
        const src = fs.readFileSync(path.join(dir, f), "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/\/\/.*/g, "");
        for (const t of missing) {
            // t { ... }, or t.something (not a file's name: that is loaded by its path)
            if (!new RegExp("(?<![\\w.\"])" + t + "(\\s*\\{|\\.(?!qml\\b)\\w)").test(src)) continue;
            console.log("not listed in its qmldir: " + t + ", used by " + path.relative(root, path.join(dir, f)));
            bad++;
        }
    }
}
walk(root);
console.log("qmldir: " + folders + " folders, " + bad + " types not listed");
process.exit(bad || !folders ? 1 : 0);

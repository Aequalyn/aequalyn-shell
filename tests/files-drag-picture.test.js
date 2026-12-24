// The file manager may take a picture (grabToImage) only of something that stays.
// Qt finishes it on its drawing thread and tells the picture's owner afterwards: of a
// row or a cell, which a click on a folder removes, that crashed the whole shell.
const fs = require("fs"), path = require("path"), assert = require("assert");
const root = path.join(__dirname, "..", "variants");
// the pane's copy of the dragged file, the window's copy of the dragged tab, the window
const stays = { "FolderPane.qml": ["dragLook"], "FmWindow.qml": ["dragCard", "root"] };
let seen = 0;
for (const v of fs.readdirSync(root)) {
    const dir = path.join(root, v, "plugins", "aequalynfm");
    if (!fs.existsSync(dir)) continue;
    for (const f of fs.readdirSync(dir).filter((n) => n.endsWith(".qml"))) {
        const s = fs.readFileSync(path.join(dir, f), "utf8");
        for (const m of s.matchAll(/([\w.]+)\.grabToImage\(/g)) {
            assert((stays[f] || []).includes(m[1]), `${v}/${f} takes a picture of ${m[1]}, which may be gone before it is done`);
            seen++;
        }
    }
}
assert(seen >= 3, "no pictures found: this test looks in the wrong place");
console.log("ok", seen);

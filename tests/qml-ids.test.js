// node tests/qml-ids.test.js -- no file names two things the same: QML then refuses the whole
// file ("id is not unique") and the plugin is gone, which no other test here would notice.
// Only ids outside delegates and components, which have names of their own, are compared.
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..");
let files = 0, bad = [];

function repeated(text) {
    const tokens = text.replace(/\/\*[\s\S]*?\*\/|\/\/[^\n]*|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'/g, m => m[0] === "/" ? " " : '""')
        .matchAll(/(component\s+\w+\s*:\s*|\w+\s*:\s*)?([A-Z][\w.]*)(?:\s+on\s+[\w.]+)?\s*\{|\{|\}|(?<![(,]\s*)\bid\s*:\s*(\w+)/g);
    // each open brace: a QML object or not (a function, a JavaScript object), in a component or not
    const scopes = [], seen = {}, twice = [];
    for (const t of tokens) {
        const at = scopes[scopes.length - 1] || { qml: false, own: false };
        if (t[0] === "}") scopes.pop();
        else if (t[3]) {
            if (!at.qml || at.own) continue;
            if (seen[t[3]]) twice.push(t[3]);
            seen[t[3]] = true;
        } else scopes.push({ qml: !!t[2], own: at.own || t[2] === "Component"
            || /^(component\s|(delegate|sourceComponent|contentItem|header|footer|highlight)\s*:)/.test(t[1] || "") });
    }
    return twice;
}
function walk(dir) {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
        const p = path.join(dir, e.name);
        if (e.isDirectory()) walk(p);
        else if (e.name.endsWith(".qml")) {
            files++;
            for (const id of repeated(fs.readFileSync(p, "utf8"))) bad.push(path.relative(root, p) + ": " + id);
        }
    }
}
if (repeated("Item { Timer { id: a } Timer { id: a } }").length !== 1 || repeated("Item { Item { id: a } Repeater { delegate: Item { id: a } } }").length) bad.push("the check itself");
walk(path.join(root, "variants"));
bad.forEach(b => console.log("FAIL two things are called", b));
console.log(`qml ids: ${files} files, ${bad.length} repeated`);
process.exit(bad.length ? 1 : 0);

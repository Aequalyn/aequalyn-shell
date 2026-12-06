// The Aequalyn login screens in the desktop theme's colours: a theme change syncs them (asking the
// gate only when they changed), the gate knows the action, and the Login screen page has the switch.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
for (const v of ["hyprland", "niri", "labwc"]) {
    const base = path.join(__dirname, "..", "variants", v);
    const read = f => fs.readFileSync(path.join(base, f), "utf8");
    ok(read("Plugins.js").includes('"command": ["/usr/local/bin/aequalyn-sddm", "gate-palette"]'), v + ": the gate pins the root half");
    const theme = read("theme-switcher/Theme.qml");
    ok(/lock-palette\.json[\s\S]{0,400}aequalyn-sddm palette sync/.test(theme), v + ": a theme change syncs the login screens' colours");
    ok(/apply; \} '\s*\n\s*\/\/[^\n]*\n\s*\+ '; \{/.test(theme), v + ": the lock screen and the login screens are separate steps");
    const page = read("settings/center/pages/LockScreens.qml");
    ok(page.includes('title: "Use my theme\'s colours"') && page.includes('["aequalyn-sddm", "palette", "status"]'), v + ": the page has the switch, read from the system");
    ok(page.includes('on ? "on" : "off"'), v + ": the switch turns it on and off");
}
console.log("login colours: " + n + " ok");

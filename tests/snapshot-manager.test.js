// node tests/snapshot-manager.test.js -- the Backup page fronts the system
// snapshots through aequalyn-snapshot-manager, the same in every variant, and
// the privileged actions are declared in the root gate's registry.
const assert = require("assert");
const fs = require("fs");
const path = require("path");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const variants = ["hyprland", "niri", "labwc"];
const pages = variants.map(v => read(`variants/${v}/settings/center/pages/Backup.qml`));
const services = variants.map(v => read(`variants/${v}/settings/center/BackupService.qml`));

ok(pages.every(p => p === pages[0]), "the Backup page is the same in every variant");
ok(services.every(s => s === services[0]), "the Backup service is the same in every variant");

for (const marker of ["System snapshots", "Take a snapshot", "pendingDelete", "deleteSelected",
                      "restoreBooted", "running now", "inSnapshot"]) {
    ok(pages[0].includes(marker), "the page has " + marker);
}
for (const marker of ["aequalyn-snapshot-manager", "selectedSnapshots", "toggleSnapshot",
                      "applySnapshotList", "restoreBooted"]) {
    ok(services[0].includes(marker), "the service has " + marker);
}
ok(services[0].includes('["aequalyn-snapshot-manager", "delete"].concat'),
   "delete passes the ids as arguments, not through a shell");

for (const v of variants) {
    const js = read(`variants/${v}/Plugins.js`);
    for (const id of ["snapshot-list", "snapshot-create", "snapshot-delete", "snapshot-restore"]) {
        ok(js.includes(`"id": "${id}"`), `${v}: declares ${id}`);
    }
    ok(js.includes('"/usr/local/bin/aequalyn-snapshot-manager", "gate-list"'),
       `${v}: pins the snapshot list command`);
    ok(js.includes('"/usr/local/bin/aequalyn-snapshot-manager", "gate-restore"'),
       `${v}: pins the snapshot restore command`);
}

console.log("snapshot manager: " + n + " checks passed");

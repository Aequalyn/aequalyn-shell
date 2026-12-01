// node tests/watchdog-switch.test.js -- a supervisor left by another desktop
// or another login is replaced, never adopted
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqsw"));
let fails = 0;
const ok = (c, what) => { if (!c) { fails++; console.log("FAIL", what); } };
for (const d of ["bin", "run", "home/.config/quickshell", "home/.config/quickshell-niri", "home/.config/quickshell-labwc"])
    fs.mkdirSync(path.join(tmp, d), { recursive: true });
for (const c of ["quickshell", "quickshell-niri", "quickshell-labwc"])
    fs.writeFileSync(path.join(tmp, "home/.config", c, "shell.qml"), "");
fs.writeFileSync(path.join(tmp, "bin/qs"),
    '#!/bin/bash\n[ "$1" = ipc ] && { echo pong; exit 0; }\nexec -a qs python3 -c "import time; time.sleep(120)" "$@"\n',
    { mode: 0o755 });
const state = path.join(tmp, "run/aequalyn-session.pid");
const env = (desktop, sid, cfg) => ({ HOME: tmp + "/home", XDG_RUNTIME_DIR: tmp + "/run",
    PATH: tmp + "/bin:" + process.env.PATH, LANG: "C.UTF-8",
    XDG_CURRENT_DESKTOP: desktop, XDG_SESSION_ID: sid,
    AEQUALYN_QS_CONFIG: tmp + "/home/.config/" + cfg });
const run = (e, ...a) => cp.spawnSync("python3", [wd, ...a],
    { env: e, encoding: "utf8", timeout: 60000 });
const status = e => { try { return JSON.parse(run(e, "status", "--json").stdout); } catch (x) { return {}; } };
const procs = what => fs.readdirSync("/proc").filter(p => /^\d+$/.test(p)).filter(p => {
    try {
        return fs.readFileSync(`/proc/${p}/cmdline`, "utf8").includes(what)
            && fs.readFileSync(`/proc/${p}/environ`, "utf8").includes("XDG_RUNTIME_DIR=" + tmp + "/run");
    } catch (e) { return false; }
}).map(Number);
const all = () => fs.readdirSync("/proc").filter(p => /^\d+$/.test(p)).filter(p => {
    try { return fs.readFileSync(`/proc/${p}/environ`, "utf8").includes("XDG_RUNTIME_DIR=" + tmp + "/run"); }
    catch (e) { return false; }
}).map(Number);
const sleep = s => cp.spawnSync("sleep", [String(s)]);
const keep = () => { const p = cp.spawn("sleep", ["120"],
    { env: { ...process.env, XDG_RUNTIME_DIR: tmp + "/run" }, stdio: "ignore" }); p.unref(); return p.pid; };
const lab = env("labwc", "4", "quickshell-labwc");
const nir = env("niri", "6", "quickshell-niri");
const oldLauncher = keep();
fs.writeFileSync(state, `${process.pid} ${oldLauncher} 4\n`);
try {
    ok(run(lab, "start").status === 0, "the labwc supervisor starts");
    sleep(1);
    let st = status(lab);
    ok(st.runner === "labwc" && String(st.config).endsWith("quickshell-labwc"),
       "it serves the labwc shell: " + JSON.stringify(st));
    const oldShell = st.shell && st.shell.pid;

    // a new login on another compositor; the old supervisor is outside the
    // logind scope and must be replaced, not adopted
    fs.writeFileSync(state, `${process.pid} ${keep()} 6\n`);
    ok(run(nir, "start").status === 0, "the niri supervisor starts");
    sleep(2);
    st = status(nir);
    ok(st.runner === "niri" && String(st.config).endsWith("quickshell-niri"),
       "it serves the niri shell: " + JSON.stringify(st));
    ok(st.shell && st.shell.pid && st.shell.pid !== oldShell, "a fresh shell was started");
    ok(procs("import time").length === 1, "only one shell is left: " + procs("import time"));
    run(nir, "stop", "--kill");
} finally {
    for (const p of all()) if (p !== process.pid) try { process.kill(p, "SIGKILL"); } catch (e) {}
    sleep(0.3);
    fs.rmSync(tmp, { recursive: true, force: true });
}
console.log(`watchdog switch: ${fails} failures`);
process.exit(fails ? 1 : 0);

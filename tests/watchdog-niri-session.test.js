// node tests/watchdog-niri-session.test.js -- a niri supervisor exits with its
// logind session, even though niri runs outside the session scope
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqwn"));
let fails = 0;
const ok = (c, what) => { if (!c) { fails++; console.log("FAIL", what); } };
for (const d of ["bin", "run", "home/.config/quickshell-niri"])
    fs.mkdirSync(path.join(tmp, d), { recursive: true });
fs.writeFileSync(path.join(tmp, "home/.config/quickshell-niri/shell.qml"), "");
fs.writeFileSync(path.join(tmp, "bin/qs"),
    '#!/bin/bash\n[ "$1" = ipc ] && { echo pong; exit 0; }\nexec -a qs python3 -c "import time; time.sleep(120)" "$@"\n',
    { mode: 0o755 });
const socket = path.join(tmp, "run/niri.sock");
fs.writeFileSync(socket, "");
const state = path.join(tmp, "run/aequalyn-session.pid");
const envOf = extra => ({ HOME: tmp + "/home", XDG_RUNTIME_DIR: tmp + "/run",
    PATH: tmp + "/bin:" + process.env.PATH, LANG: "C.UTF-8",
    XDG_CURRENT_DESKTOP: "niri", XDG_SESSION_ID: "7", NIRI_SOCKET: socket, ...extra });
const run = (...a) => cp.spawnSync("python3", [wd, ...a],
    { env: envOf(), encoding: "utf8", timeout: 60000 });
const procs = what => fs.readdirSync("/proc").filter(p => /^\d+$/.test(p)).filter(p => {
    try {
        return fs.readFileSync(`/proc/${p}/cmdline`, "utf8").includes(what)
            && fs.readFileSync(`/proc/${p}/environ`, "utf8").includes("XDG_RUNTIME_DIR=" + tmp + "/run");
    } catch (e) { return false; }
}).map(Number);
const all = () => fs.readdirSync("/proc").filter(p => /^\d+$/.test(p)).filter(p => {
    try { return fs.readFileSync(`/proc/${p}/environ`, "utf8").includes("XDG_RUNTIME_DIR=" + tmp); }
    catch (e) { return false; }
}).map(Number);
const sleep = s => cp.spawnSync("sleep", [String(s)]);
const child = () => cp.spawn("sleep", ["120"], { env: envOf(), stdio: "ignore" });
const wrapper = child(), compositor = child();
fs.writeFileSync(state, `${wrapper.pid} ${compositor.pid} 7\n`);
try {
    ok(run("start").status === 0, "it starts");
    sleep(1);
    let st = {};
    try { st = JSON.parse(cp.spawnSync("python3", [wd, "status", "--json"],
        { env: envOf(), encoding: "utf8", timeout: 30000 }).stdout); } catch (e) {}
    ok(st.runner === "niri" && String(st.config).endsWith("quickshell-niri"),
       "a thin service environment still chooses the niri shell: " + JSON.stringify(st));
    ok(procs("aequalyn-watchdog").length === 1 && procs("import time").length === 1,
       "one supervisor, one shell");

    // the wrapper (the logind session) ends; niri itself may still be winding down
    wrapper.kill("SIGTERM");
    sleep(7);
    ok(procs("aequalyn-watchdog").length === 0,
       "the supervisor left with its session: " + procs("aequalyn-watchdog"));
    ok(procs("import time").length === 0,
       "and its shell too: " + procs("import time"));
    ok(!fs.existsSync(path.join(tmp, "run/aequalyn-watchdog.stopped")),
       "not a deliberate stop: ensure may start one");
} finally {
    for (const p of all()) if (p !== process.pid) try { process.kill(p, "SIGKILL"); } catch (e) {}
    for (const p of [wrapper, compositor]) try { p.kill("SIGKILL"); } catch (e) {}
    sleep(0.3);
    fs.rmSync(tmp, { recursive: true, force: true });
}
console.log(`watchdog niri session: ${fails} failures`);
process.exit(fails ? 1 : 0);

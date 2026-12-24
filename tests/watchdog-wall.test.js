// node tests/watchdog-wall.test.js -- a Store plugin's process runs behind its wall (bubblewrap)
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqwall"));
let fails = 0;
const ok = (c, what) => { if (!c) { fails++; console.log("FAIL", what); } };
const home = tmp + "/home", store = home + "/.local/share/aequalyn/plugins";
for (const d of ["run", "home/.config/quickshell", "home/.config/aequalyn", store + "/good", store + "/greedy", store + "/plain"])
    fs.mkdirSync(d.startsWith("/") ? d : path.join(tmp, d), { recursive: true });
const manifest = needs => JSON.stringify({ id: "x", label: "x", version: "1", entry: "Main.qml", group: "background", needs });
fs.writeFileSync(store + "/good/plugin.json", manifest({ network: true, notify: true, files: ["~/Music:read", "~/Notes:write"],
                                                       logins: ["github", "facebook"] }));
fs.writeFileSync(store + "/greedy/plugin.json", manifest({ network: "yes", files: ["~/.ssh:read", "~/.config:read", "/etc:read",
    "~/../other:read", "~/.config/aequalyn/watchdog.json:write", "~/.local/bin:write", "~/.config/kitty:write", "~:read", "~/ok"] }));
fs.writeFileSync(store + "/plain/plugin.json", manifest(undefined));
// split plugins: a display half in the shell, a worker behind the wall
const split = (id, worker, file) => {
    fs.mkdirSync(store + "/" + id, { recursive: true });
    fs.writeFileSync(store + "/" + id + "/Main.qml", "");
    if (file) fs.writeFileSync(store + "/" + id + "/" + file, "");
    fs.writeFileSync(store + "/" + id + "/plugin.json", JSON.stringify({ id, label: id, version: "1", entry: "Main.qml",
        group: "key", worker }));
};
split("halves", "Worker.qml", "Worker.qml");
split("oldstyle", undefined, null);
split("sneaky", "../../evil.qml", null);
split("missing", "Gone.qml", null);

// the watchdog is a script: load it as a module, with this home, and ask it
const py = `
import importlib.machinery, importlib.util, json, sys
loader = importlib.machinery.SourceFileLoader("wd", ${JSON.stringify(wd)})
spec = importlib.util.spec_from_loader("wd", loader)
wd = importlib.util.module_from_spec(spec)
sys.modules["wd"] = wd
loader.exec_module(wd)
wd.log = lambda m: None
wd.BWRAP = "/usr/bin/bwrap"
wd.start_bus_proxy = lambda name, addr, logf: (99 if addr else None)
wd.start_wayland_wall = lambda name, logf, helpers: wd.wall_private(name) / "wayland"
out = {}
for pid in ("good", "greedy", "plain"):
    n = wd.store_needs(pid)
    out[pid] = {"network": n["network"], "notify": n["notify"], "files": [[str(p), w] for p, w in n["files"]]}
env = {"HOME": ${JSON.stringify(home)}, "PATH": "/x", "GITHUB_TOKEN": "t", "SSH_AUTH_SOCK": "/s", "DISPLAY": ":0",
       "HYPRLAND_INSTANCE_SIGNATURE": "h", "QT_SCALE_FACTOR": "1", "WAYLAND_DISPLAY": "wayland-1",
       "XDG_RUNTIME_DIR": ${JSON.stringify(tmp + "/run")}, "DBUS_SESSION_BUS_ADDRESS": "unix:path=/b"}
out["env"] = sorted(wd.wall_env(env))
for pid, bus in (("good", "unix:path=/b"), ("plain", "unix:path=/b")):
    e = wd.wall_env(env)
    args, fds = wd.wall_args(pid, wd.HOSTS_DIR / pid, e, bus, None)
    out["args_" + pid] = args
    out["fds_" + pid] = fds
    out["bus_" + pid] = e.get("DBUS_SESSION_BUS_ADDRESS", "")
# no gatekeeper, no wall: a plugin never gets the real display
real_gate = wd.start_wayland_wall
wd.start_wayland_wall = lambda name, logf, helpers: None
try:
    wd.wall_args("plain", wd.HOSTS_DIR / "plain", wd.wall_env(env), "", None)
    out["nogate"] = "started"
except OSError as e:
    out["nogate"] = str(e)
wd.start_wayland_wall = real_gate
class U: pass
u = U(); u.kind = "plugin"; u.name = "good"
out["walled"] = [wd.walled(u, {}), wd.walled(u, {"wallStorePlugins": False})]
u.name = "nightLight"; out["walled"].append(wd.walled(u, {}))
u.kind = "shell"; u.name = "good"; out["walled"].append(wd.walled(u, {}))
# the seccomp filter, tried for real: plain work runs, a new namespace does not
import os, shutil, subprocess
fd = wd.seccomp_filter()
out["seccomp"] = "none"
if fd is not None and shutil.which("bwrap"):
    r = subprocess.run(["bwrap", "--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib",
                        "--symlink", "usr/lib", "/lib64", "--proc", "/proc", "--dev", "/dev", "--unshare-all", "--die-with-parent",
                        "--seccomp", str(fd), "--", "sh", "-c", "echo plain; unshare -U true 2>&1 || echo refused"],
                       pass_fds=[fd], capture_output=True, text=True, timeout=20)
    out["seccomp"] = r.stdout
out["store"] = {k: v.rsplit("/", 1)[-1] for k, v in wd.sandbox_store().items()}
print(json.dumps(out))
`;
try {
    const r = cp.spawnSync("python3", ["-c", py], { encoding: "utf8", timeout: 60000,
        env: { PATH: process.env.PATH, HOME: home, XDG_RUNTIME_DIR: tmp + "/run", XDG_STATE_HOME: home + "/.local/state",
               XDG_CONFIG_HOME: home + "/.config", XDG_DATA_HOME: home + "/.local/share" } });
    let o = {};
    try { o = JSON.parse(r.stdout); } catch (e) { ok(false, "the watchdog answers: " + (r.stderr || "").slice(-400)); }
    if (o.good) {
        ok(o.good.network && o.good.notify, "declared network and notifications are kept");
        ok(JSON.stringify(o.good.files) === JSON.stringify([[home + "/Music", false], [home + "/Notes", true]]),
           "declared folders, read or write: " + JSON.stringify(o.good.files));
        ok(!o.greedy.network, "only true is a yes");
        ok(o.greedy.files.length === 1 && o.greedy.files[0][0] === home + "/ok" && o.greedy.files[0][1] === false,
           "keys, a folder holding them, outside the home, Aequalyn's own, a terminal's settings and the whole home are never given: " + JSON.stringify(o.greedy.files));
        ok(!o.plain.network && !o.plain.notify && o.plain.files.length === 0, "nothing declared, nothing given");
        ok(JSON.stringify(o.env) === JSON.stringify(["HOME", "PATH", "QT_SCALE_FACTOR", "WAYLAND_DISPLAY", "XDG_RUNTIME_DIR"]),
           "tokens, agents, X11, Hyprland and the real bus stay out: " + o.env);
        const a = o.args_good.join(" "), b = o.args_plain.join(" ");
        ok(o.args_good[0] === "/usr/bin/bwrap" && o.args_good[o.args_good.length - 1] === "--", "bwrap first, the host after --");
        ok(a.includes("--tmpfs " + home + " ") && a.indexOf("--tmpfs " + home + " ") < a.indexOf(store + "/good"),
           "an empty home, its own folders put back on it");
        ok(a.includes(`--ro-bind-try ${store}/good ${store}/good`) && a.includes(`--bind ${home}/.local/state/aequalyn/good`),
           "its code read-only, its storage writable");
        ok(a.includes(`--ro-bind-try ${home}/Music ${home}/Music`) && a.includes(`--bind-try ${home}/Notes ${home}/Notes`),
           "its declared folders, as declared");
        ok(a.includes("--unshare-all") && a.includes("--share-net") && !b.includes("--share-net"), "network only when declared");
        ok(a.includes(`--ro-bind-try ${home}/.config/gh ${home}/.config/gh`) && !a.includes("facebook")
           && !a.includes(`--bind-try ${home}/.config/gh`) && !b.includes(".config/gh"),
           "a declared login is read-only, an unknown one is ignored, none when not declared");
        ok(a.includes("--sync-fd 99") && o.fds_good[0] === 99 && !o.fds_plain.includes(99) && o.bus_good.endsWith("/run/bus") && o.bus_plain === "",
           "a filtered bus only when notifications are declared");
        ok(a.includes(`--ro-bind ${tmp}/run/aequalyn-sandbox/good/wayland ${tmp}/run/wayland-1`)
           && !a.includes(`--ro-bind ${tmp}/run/wayland-1 `), "its display is its gatekeeper, never the compositor's own socket");
        ok(String(o.nogate).includes("gatekeeper"), "without its gatekeeper it does not start: " + o.nogate);
        ok(a.includes(`--bind ${tmp}/run/aequalyn-sandbox/good/quickshell ${tmp}/run/quickshell`),
           "its own instance list: the main shell's IPC is out of reach");
        ok(!b.includes("/.ssh") && !b.includes("hypr") && b.includes("--cap-drop ALL") && b.includes("--new-session"),
           "no keys, no Hyprland, no capabilities, no terminal to type into");
        ok(o.seccomp === "none" || (o.seccomp.includes("plain") && o.seccomp.includes("refused")),
           "the seccomp filter lets plain work through and refuses a new namespace: " + o.seccomp);
        ok(a.includes("--seccomp "), "the wall carries the seccomp filter");
        ok(JSON.stringify(o.store) === JSON.stringify({ halves: "Worker.qml" }),
           "a split plugin's worker runs walled; an in-shell plugin, a worker path that leaves its folder or is missing, do not: "
           + JSON.stringify(o.store));
        ok(o.walled.join() === "true,false,false,false", "Store plugins are walled, unless turned off; built-ins and the shell are not: " + o.walled);
    }

    // and for real, when bubblewrap is here: a walled process sees none of the home
    if (fs.existsSync("/usr/bin/bwrap")) {
        fs.mkdirSync(home + "/.ssh", { recursive: true });
        fs.writeFileSync(home + "/.ssh/id_test", "secret");
        const r2 = cp.spawnSync("bwrap", ["--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib",
            "--symlink", "usr/lib", "/lib64", "--proc", "/proc", "--dev", "/dev", "--tmpfs", home, "--unshare-all", "--new-session",
            "--die-with-parent", "--cap-drop", "ALL", "--", "sh", "-c", `cat ${home}/.ssh/id_test 2>/dev/null || echo hidden`],
            { encoding: "utf8", timeout: 20000 });
        ok(r2.stdout.trim() === "hidden", "behind the wall the keys are not there: " + (r2.stdout + r2.stderr).slice(-200));
    }
} finally {
    fs.rmSync(tmp, { recursive: true, force: true });
}
console.log(`watchdog wall: ${fails} failures`);
process.exit(fails ? 1 : 0);

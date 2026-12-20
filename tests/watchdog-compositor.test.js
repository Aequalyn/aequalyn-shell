// node tests/watchdog-compositor.test.js -- the desktop's windows for walled plugins, through the
// watchdog: what they see, and the checked requests "manage" may make (never the compositor's socket)
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqcomp"));
const home = tmp + "/home", store = home + "/.local/share/aequalyn/plugins", bin = tmp + "/bin", run = tmp + "/run";
for (const d of [bin, run, home + "/.local/share/applications"]) fs.mkdirSync(d, { recursive: true });
const plugin = (id, needs) => {
    fs.mkdirSync(store + "/" + id, { recursive: true });
    fs.writeFileSync(store + "/" + id + "/plugin.json", JSON.stringify({ id, label: id, version: "1", entry: "Main.qml",
        group: "screen", worker: "Worker.qml", needs }));
};
plugin("minimap", { compositor: "manage" });
plugin("peek", { compositor: "read", titles: true });
plugin("bold", { compositor: "everything", titles: true });
plugin("none", { network: true });
fs.writeFileSync(home + "/.local/share/applications/firefox.desktop", "[Desktop Entry]\nName=Firefox\nExec=firefox\n");
// the compositors' own tools, faked: they answer from files and log what they were asked
const log = tmp + "/calls.log";
fs.writeFileSync(bin + "/hyprctl", `#!/bin/sh
echo "hyprctl $*" >> ${log}
case "$2" in
workspaces) echo '[{"id":1,"name":"1","monitor":"eDP-1","windows":2},{"id":2,"name":"2","monitor":"eDP-1","windows":0},{"id":-98,"name":"special:magic","monitor":"eDP-1","windows":1}]';;
clients) echo '[{"address":"0xa1","class":"kitty","title":"secret.txt - vim","workspace":{"id":1},"mapped":true,"at":[0,0],"size":[800,600]},
                {"address":"0xb2","class":"firefox","title":"My bank","workspace":{"id":1},"mapped":true,"floating":true,"at":[10,10],"size":[400,300]},
                {"address":"0xc3","class":"notes","title":"x","workspace":{"id":-98},"mapped":true}]';;
activeworkspace) echo '{"id":1}';;
activewindow) echo '{"address":"0xa1"}';;
esac
[ "$1" = dispatch ] && exit 0
exit 0
`);
fs.writeFileSync(bin + "/niri", `#!/bin/sh
echo "niri $*" >> ${log}
case "$*" in
"msg --json workspaces") echo '[{"id":7,"idx":1,"name":null,"output":"eDP-1","is_active":true},{"id":9,"idx":2,"name":"web","output":"eDP-1","is_active":false}]';;
"msg --json windows") echo '[{"id":41,"app_id":"kitty","title":"t","workspace_id":7,"is_focused":true,"is_floating":false}]';;
esac
exit 0
`);
fs.writeFileSync(bin + "/gio", `#!/bin/sh\necho "gio $*" >> ${log}\n`);
for (const f of ["hyprctl", "niri", "gio"]) fs.chmodSync(bin + "/" + f, 0o755);

const py = `
import importlib.machinery, importlib.util, json, os, sys, time
from pathlib import Path
loader = importlib.machinery.SourceFileLoader("wd", ${JSON.stringify(wd)})
spec = importlib.util.spec_from_loader("wd", loader)
wd = importlib.util.module_from_spec(spec); sys.modules["wd"] = wd; loader.exec_module(wd)
logs = []
wd.log = lambda m: logs.append(m)
out = {}
out["needs"] = {p: {k: wd.store_needs(p)[k] for k in ("compositor", "titles")} for p in ("minimap", "peek", "bold", "none")}
look = wd.compositor_look("hyprland")
out["look"] = look
class U:
    def __init__(s, n): s.name, s.kind, s.walled, s.alive = n, "plugin", True, True
class S: pass
sup = S(); sup.units = {n: U(n) for n in ("minimap", "peek", "bold", "none")}; sup.shutting_down = False
b = wd.CompositorBroker(sup)
out["clients"] = sorted(b.clients())
for pid, n in b.clients().items(): b.write_state(pid, n, look)
st = lambda p: json.loads((b.folder(p) / "state.json").read_text())
out["peek_titles"] = [w.get("title") for w in st("peek")["windows"]]
out["minimap_titles"] = [w.get("title") for w in st("minimap")["windows"]]
out["levels"] = [st("minimap")["level"], st("peek")["level"]]
os.makedirs(b.folder("minimap"), exist_ok=True)
calls = Path(${JSON.stringify(log)})
def worker(reqs):
    (b.folder("minimap") / "requests.json").write_text(json.dumps({"requests": reqs}))
def acted():
    d = wd.RUNTIME / "aequalyn" / "acted"; d.mkdir(parents=True, exist_ok=True); (d / "minimap").write_text("1")
def display(reqs):
    d = wd.RUNTIME / "aequalyn" / "compositor"; d.mkdir(parents=True, exist_ok=True)
    (d / "minimap.json").write_text(json.dumps({"requests": reqs}))
    acted()        # as KitCompositor does: every request from the display half stamps that it was used
def acted():
    d = wd.RUNTIME / "aequalyn" / "acted"; d.mkdir(parents=True, exist_ok=True); (d / "minimap").write_text("1")
seq = [time.time() * 1e6]
def r(**k):
    seq[0] += 1; k["seq"] = seq[0]; return k
def go(display_side=False):
    calls.write_text(""); logs.clear()
    b.handle_requests("minimap", "hyprland", look, display_side=display_side)
    return calls.read_text().strip().splitlines(), list(logs)
# nobody used it: the worker cannot act; a stamp it forges in its own folder does not count
worker([r(action="focus", window="0xb2")])
(b.folder("minimap") / "acted").write_text("1")
out["unused"] = go()
# someone used its display half
acted()
worker([r(action="focus", window="0xb2"), r(action="move", window="0xa1", workspace=2), r(action="workspace", workspace=2),
        r(action="launch", app="firefox", workspace=2)])
out["used"] = go()[0]
worker([r(action="focus", window="0xzz"), r(action="move", window="0xa1", workspace=99), r(action="launch", app="../../bin/sh", workspace=1),
        r(action="launch", app="nope", workspace=1), r(action="exec", cmd="rm -rf ~"), r(action="focus", window="0xc3")])
out["refused"] = go()
time.sleep(1.1)
worker([r(action="workspace", workspace=1) for _ in range(9)])
out["burst"] = len([c for c in go()[0] if "dispatch" in c])
time.sleep(1.1)
worker([r(action="focus", window="0xb2")])
out["replay"] = go()[0]
# the display half's own requests, from where the wall cannot reach
time.sleep(1.1)
display([r(action="focus", window="0xa1")])
out["display"] = go(display_side=True)[0]
# read only: nothing is acted on
out["peek_acts"] = (lambda: (b.write_state("peek", wd.store_needs("peek"), look), None))() and None
# niri and labwc
out["niri"] = wd.compositor_look("niri")
calls.write_text("")
wd.compositor_act("niri", out["niri"], {"action": "move", "window": "41", "workspace": 9})
wd.compositor_act("niri", out["niri"], {"action": "workspace", "workspace": 9})
out["niri_calls"] = calls.read_text().strip().splitlines()
# the rest of what a minimap does: close, the launcher, and niri's order
calls.write_text("")
opened = []
out["more"] = {
  "close": wd.compositor_act("hyprland", look, {"action": "close", "window": "0xa1"}),
  "h_order": wd.compositor_act("hyprland", look, {"action": "order", "workspace": 1, "index": 2}),
  "launcher": wd.compositor_act("hyprland", look, {"action": "launcher", "workspace": 2}, lambda: opened.append(1) or True),
  "no_launcher": wd.compositor_act("hyprland", look, {"action": "launcher", "workspace": 2}),
}
out["more_calls"] = calls.read_text().strip().splitlines()
out["opened"] = len(opened)
import socket as so, threading as th
sock = str(Path(os.environ["XDG_RUNTIME_DIR"]) / "niri.sock")
srv = so.socket(so.AF_UNIX, so.SOCK_STREAM); srv.bind(sock); srv.listen(1)
got = []
def serve():
    c, _ = srv.accept(); got.append(json.loads(c.makefile("r").readline())); c.sendall(b'{"Ok":"Handled"}\\n'); c.close()
t = th.Thread(target=serve); t.start()
os.environ["NIRI_SOCKET"] = sock
calls.write_text("")
n = out["niri"]
out["more"].update({
  "n_order": wd.compositor_act("niri", n, {"action": "order", "workspace": 9, "index": 1}),
  "n_close": wd.compositor_act("niri", n, {"action": "close", "window": "41"}),
  "n_place": wd.compositor_act("niri", n, {"action": "place", "window": "41", "index": 1}),
  "n_far": wd.compositor_act("niri", n, {"action": "place", "window": "41", "index": 5}),
  "n_bad": wd.compositor_act("niri", n, {"action": "order", "workspace": 9, "index": "1"}),
})
t.join(3)
out["niri_sock"] = got
out["niri_more"] = calls.read_text().strip().splitlines()
out["labwc"] = wd.compositor_look("labwc")
print(json.dumps(out))
`;
const env = Object.assign({}, process.env, { HOME: home, XDG_RUNTIME_DIR: run, XDG_DATA_HOME: home + "/.local/share",
    XDG_STATE_HOME: home + "/.local/state", XDG_DATA_DIRS: tmp + "/none", PATH: bin + ":" + process.env.PATH, AEQUALYN_COMPOSITOR: "hyprland" });
const res = cp.spawnSync("python3", ["-c", py], { env, encoding: "utf8" });
let fails = 0;
const ok = (c, what) => { if (!c) { fails++; console.log("FAIL", what); } };
if (res.status !== 0) { console.log(res.stderr); process.exit(1); }
const o = JSON.parse(res.stdout.trim().split("\n").pop());

ok(o.needs.minimap.compositor === "manage" && o.needs.peek.compositor === "read" && o.needs.peek.titles === true,
   "the need is read from plugin.json");
ok(o.needs.bold.compositor === "" && o.needs.bold.titles === false && o.needs.none.compositor === "",
   "anything but read or manage gives nothing, titles included");
ok(JSON.stringify(o.clients) === '["minimap","peek"]', "only plugins with the need are served");
ok(o.look.available && o.look.workspaces.map(w => w.id).join() === "1,2" && o.look.windows.length === 2,
   "the desktop as it is, the scratchpad left out");
ok(o.look.windows[0].focused && o.look.windows[1].floating, "focus and floating are told");
ok(o.peek_titles.join("|") === "secret.txt - vim|My bank", "titles for the one that asked for them");
ok(o.minimap_titles.every(t => t == null), "and for no one else");
ok(o.levels.join() === "manage,read", "each sees what it may do");
ok(o.unused[0].filter(c => c.includes("dispatch")).length === 0 && o.unused[1].some(m => m.includes("not asked for")),
   "nobody used it: the worker's request is refused, a stamp forged in its own folder does not count");
ok(o.used.includes('hyprctl dispatch hl.dsp.focus({ window = "address:0xb2" })'), "focus a window");
ok(o.used.includes('hyprctl dispatch hl.dsp.window.move({ workspace = "2" })'), "move a window to a workspace");
ok(o.used.includes('hyprctl dispatch hl.dsp.focus({ workspace = "2" })'), "show a workspace");
ok(o.used.some(c => c.startsWith("gio launch") && c.endsWith("firefox.desktop")), "open an installed app");
const refused = o.refused[1].join("\n");
ok(o.refused[0].filter(c => c.includes("dispatch") || c.startsWith("gio")).length === 0, "nothing else runs");
for (const why of ["no such window", "no such workspace", "no such app", "unknown action"])
    ok(refused.includes(why), "refused: " + why);
ok(o.burst === 5, `at most five a second (${o.burst})`);
ok(o.replay.filter(c => c.includes("dispatch")).length === 1, "a new request after an old one runs once");
ok(o.display.includes('hyprctl dispatch hl.dsp.focus({ window = "address:0xa1" })'), "the display half's own requests run");
{ const at = o.display.indexOf('hyprctl dispatch hl.dsp.focus({ window = "address:0xa1" })');
  ok(at >= 0 && o.display.slice(at + 1).includes("hyprctl -j clients"),
     "after an action the desktop is read again, so the next request is checked against it as it is"); }
ok(o.niri.available && o.niri.workspaces.length === 2 && o.niri.windows[0].app === "kitty", "niri is read too");
ok(o.niri_calls.includes("niri msg action move-window-to-workspace --window-id 41 --focus false 2")
   && o.niri_calls.includes("niri msg action focus-workspace 2"), "and acted on, by the workspace's place on its output");
ok(o.look.can.includes("close") && !o.look.can.includes("order") && o.niri.can.includes("order"),
   "each desktop says what it can do");
ok(o.look.workspaces.map(w => w.index).join() === "1,2" && o.niri.workspaces[1].index === 2 && o.look.windows[0].urgent === false,
   "places and urgency are told");
ok(o.more.close === "" && o.more_calls.includes('hyprctl dispatch hl.dsp.window.close({ window = "address:0xa1" })'), "close a window");
ok(o.more.h_order === "this desktop has no way to do that", "no order on Hyprland, said plainly");
ok(o.more.launcher === "" && o.opened === 1 && o.more_calls.includes('hyprctl dispatch hl.dsp.focus({ workspace = "2" })'),
   "the launcher opens on the workspace");
ok(o.more.no_launcher !== "", "no launcher to open: refused");
ok(o.more.n_order === "" && JSON.stringify(o.niri_sock[0]) === '{"Action":{"MoveWorkspaceToIndex":{"index":1,"reference":{"Id":9}}}}',
   "niri reorders a workspace by its id");
ok(o.more.n_close === "" && o.niri_more.includes("niri msg action close-window --id 41"), "niri closes a window");
ok(o.more.n_place === "" && o.niri_more.includes("niri msg action move-column-to-index 1"), "niri places a window's column");
ok(o.more.n_far === "no such place" && o.more.n_bad === "no such place", "a place that is not there is refused");
// the QML side: an Item's own focus/state/visible... would hide functions of the same name
for (const v of ["hyprland", "niri", "labwc"]) {
    const qml = fs.readFileSync(`${__dirname}/../variants/${v}/plugins/kit/KitCompositor.qml`, "utf8");
    ok(/^Scope \{/m.test(qml) && !/^Item \{/m.test(qml), `${v}: KitCompositor is a Scope, so focus() is its own`);
    const fns = [...qml.matchAll(/^\s*function (\w+)\(/gm)].map(m => m[1]);
    ok(["focus", "move", "close", "launch", "place", "showWorkspace", "openLauncher", "orderWorkspace"].every(f => fns.includes(f)),
       `${v}: every action is there`);
}
ok(o.labwc.available === false, "labwc cannot be read: plugins are told so, nothing is made up");
fs.rmSync(tmp, { recursive: true, force: true });
console.log(fails ? `compositor: ${fails} failed` : "compositor: ok");
process.exit(fails ? 1 : 0);

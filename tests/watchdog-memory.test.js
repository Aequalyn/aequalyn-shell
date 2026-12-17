// A machine out of memory answers no heartbeat in time. The watchdog then waits, as killing and
// starting the shell only asks for more; a shell that hangs on a healthy machine still goes.
const cp = require("child_process"), path = require("path"), assert = require("assert");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const r = cp.spawnSync("python3", ["-B", "-c", `
import importlib.util, sys, tempfile, os, types
from importlib.machinery import SourceFileLoader
l = SourceFileLoader("wd", sys.argv[1]); m = importlib.util.module_from_spec(importlib.util.spec_from_loader("wd", l))
sys.modules["wd"] = m; l.exec_module(m)
def f(t):
    h = tempfile.NamedTemporaryFile("w", delete=False); h.write(t); h.close(); return h.name
calm = f("some avg10=0.50 avg60=0 avg300=0 total=1\\nfull avg10=0.00 avg60=0 avg300=0 total=1\\n")
hard = f("some avg10=63.10 avg60=0 avg300=0 total=1\\nfull avg10=40.00 avg60=0 avg300=0 total=1\\n")
roomy = f("MemTotal: 16000000 kB\\nMemAvailable: 8000000 kB\\n")
empty = f("MemTotal: 16000000 kB\\nMemAvailable: 100000 kB\\n")
assert not m.short_of_memory(calm, roomy)
assert m.short_of_memory(hard, roomy)
assert m.short_of_memory(calm, empty)
assert m.short_of_memory("/nonexistent", empty) and not m.short_of_memory("/nonexistent", "/nonexistent")
m.log = lambda *a: None
def misses(short, rounds):
    stopped = []
    unit = types.SimpleNamespace(alive=True, started_at=0, current_pid=1, kind="shell", walled=False, name="shell", hb_misses=0, hb_excused=0)
    me = types.SimpleNamespace(conf=m.DEFAULTS, units={"shell": unit}, stop_unit=lambda u, w: stopped.append(w),
                               record_failure=lambda *a: None, schedule_restart=lambda u: None)
    m.short_of_memory = lambda: short
    m.subprocess = types.SimpleNamespace(run=lambda *a, **k: types.SimpleNamespace(returncode=1, stdout=""), TimeoutExpired=TimeoutError, SubprocessError=OSError)
    n = 0
    while not stopped and n < rounds:
        m.Supervisor.check_heartbeats(me) if hasattr(m, "Supervisor") else m.Watchdog.check_heartbeats(me); n += 1
    return n if stopped else 0
assert misses(False, 20) == 2, "hung: stopped at the second miss"
assert misses(True, 9) == 0, "short of memory: waits"
assert misses(True, 20) == 11, "but not for ever"
print("ok")
`, wd], { encoding: "utf8" });
assert.strictEqual(r.status, 0, r.stderr);
console.log("watchdog-memory: ok");

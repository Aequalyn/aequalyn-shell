// node tests/watchdog-video.test.js -- on hybrid graphics the shell's videos stay
// off the NVIDIA card (a CUDA client there breaks suspend), and only there
const fs = require("fs"), os = require("os"), path = require("path"), cp = require("child_process");
const wd = path.join(__dirname, "../tools/watchdog/aequalyn-watchdog");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "aqwv"));
let fails = 0, checks = 0;
const ok = (c, what) => { checks++; if (!c) { fails++; console.log("FAIL", what); } };

// a fake /sys/class/drm: cards with a vendor, connectors without one
const drm = (name, cards) => {
    const d = path.join(tmp, name);
    for (const [card, vendor] of Object.entries(cards)) {
        fs.mkdirSync(path.join(d, card, "device"), { recursive: true });
        if (vendor) fs.writeFileSync(path.join(d, card, "device/vendor"), vendor + "\n");
    }
    return d;
};
// the two functions as the watchdog defines them, run on their own
const py = `
import ast, json, sys
from pathlib import Path
src = open(sys.argv[1]).read()
tree = ast.parse(src)
keep = [n for n in tree.body if isinstance(n, ast.FunctionDef)
        and n.name in ("nvidia_beside_another_gpu", "keep_video_off_nvidia")]
ns = {"Path": Path, "DRM_SYSFS": Path("/nonexistent")}
exec(compile(ast.Module(body=keep, type_ignores=[]), "wd", "exec"), ns)
env = json.loads(sys.argv[3])
ns["keep_video_off_nvidia"](env, Path(sys.argv[2]))
print(json.dumps(env))
`;
const run = (dir, env = {}) => JSON.parse(cp.execFileSync("python3",
    ["-c", py, wd, dir, JSON.stringify(env)], { encoding: "utf8" }));
const D = "QT_FFMPEG_DECODING_HW_DEVICE_TYPES", E = "QT_FFMPEG_ENCODING_HW_DEVICE_TYPES";
try {
    const hybrid = drm("hybrid", { card0: "0x10de", card1: "0x8086", "card1-eDP-1": "" });
    let env = run(hybrid);
    ok(env[D] === "vaapi" && env[E] === "vaapi", "hybrid: decode and encode on VA-API: " + JSON.stringify(env));
    env = run(hybrid, { [D]: "cuda" });
    ok(env[D] === "cuda" && env[E] === "vaapi", "a value already set wins: " + JSON.stringify(env));
    env = run(drm("amd-hybrid", { card0: "0x1002", card1: "0x10de" }));
    ok(env[D] === "vaapi", "AMD + NVIDIA is hybrid too");
    env = run(drm("nvidia-only", { card0: "0x10de", "card0-DP-1": "" }));
    ok(!(D in env) && !(E in env), "NVIDIA alone keeps its own decoders: " + JSON.stringify(env));
    env = run(drm("intel-only", { card0: "0x8086" }));
    ok(!(D in env), "no NVIDIA card: nothing changes");
    env = run(path.join(tmp, "missing"));
    ok(!(D in env), "no DRM directory: nothing changes");

    const src = fs.readFileSync(wd, "utf8");
    ok(/quiet_wayland_logs\(env\)\n\s+keep_video_off_nvidia\(env\)/.test(src),
       "the shell and every plugin host start with it");
} finally {
    fs.rmSync(tmp, { recursive: true, force: true });
}
if (fails) { console.log(`watchdog-video: ${fails} of ${checks} checks failed`); process.exit(1); }
console.log(`watchdog-video: ${checks} checks passed`);

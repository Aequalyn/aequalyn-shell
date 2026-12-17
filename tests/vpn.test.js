// node tests/vpn.test.js -- tools/vpn/aequalyn-vpn: which files it takes, and what it makes of
// them. Only --dry-run: nothing is given to NetworkManager.
const { spawnSync } = require("child_process");
const fs = require("fs"), os = require("os"), path = require("path"), crypto = require("crypto");
const tool = path.join(__dirname, "../tools/vpn/aequalyn-vpn");
const dir = fs.mkdtempSync(path.join(os.tmpdir(), "vpn-"));
let fails = 0, n = 0;
const ok = (c, what) => { n++; if (!c) { fails++; console.log("FAIL", what); } };
const run = (args, input) => { const r = spawnSync("python3", [tool, ...args], { input, encoding: "utf8" }); try { return JSON.parse(r.stdout); } catch (e) { return { ok: false, error: r.stderr }; } };
const file = (name, text) => { const p = path.join(dir, name); fs.writeFileSync(p, text); return p; };
const K = () => crypto.randomBytes(32).toString("base64");
const wg = (extra, peer) => `[Interface]\nPrivateKey = ${K()}\nAddress = 10.2.0.2/32\n${extra || ""}\n[Peer]\nPublicKey = ${K()}\nAllowedIPs = 0.0.0.0/0\nEndpoint = vpn.example.org:51820\n${peer || ""}`;

const good = run(["check", file("my vpn.conf", wg("DNS = 1.1.1.1\nPostUp = touch /tmp/x"))]);
ok(good.ok && good.kind === "wireguard" && good.name === "my vpn" && good.login === false, "a WireGuard file");
ok(good.ignored.join() === "PostUp", "its commands are named, not run");
ok(!run(["check", file("a.conf", wg().replace(/PrivateKey = .*/, "PrivateKey = nonsense"))]).ok, "a bad key");
ok(!run(["check", file("b.conf", wg().split("[Peer]")[0])]).ok, "no server");
ok(!run(["check", file("c.conf", wg("Address = 999.1.1.1"))]).ok, "a bad address");
ok(!run(["check", file("d.conf", "hello = 1\n")]).ok, "not a VPN at all");
ok(!run(["check", "relative.conf"]).ok && !run(["check", path.join(dir, "none.conf")]).ok, "no such file");
const ov = run(["check", file("w.ovpn", "client\ndev tun\nremote vpn.example.org 1194\nauth-user-pass\n")]);
const gi = spawnSync("python3", ["-c", "import gi; gi.require_version('NM', '1.0'); from gi.repository import NM"]).status === 0;
if (gi) {
    ok(ov.ok && ov.kind === "openvpn" && ov.login === true, "an OpenVPN file that wants a sign-in");
    const f = file("a-very-long-provider-name.conf", wg("DNS = 1.1.1.1"));
    const d = run(["add", "--dry-run"], JSON.stringify({ file: f, name: "Work" }));
    ok(d.ok && d.valid && d.profile.connection.id === "Work", "a profile NetworkManager accepts: " + d.error);
    ok(d.interface.length <= 15 && /^[A-Za-z0-9_-]+$/.test(d.interface), "an interface name the kernel takes");
    ok(d.profile.connection.autoconnect === false && d.profile.connection.permissions.length === 1, "yours alone, and off until you turn it on");
    ok(d.profile.ipv4["dns-search"].includes("~") && d.profile.ipv4["dns-priority"] < 0, "all names are asked through it when all traffic is");
    ok(d.profile.ipv6.method === "disabled", "no IPv6 address, no IPv6 on it");
    ok(!JSON.stringify(d).includes(fs.readFileSync(f, "utf8").match(/PrivateKey = (.*)/)[1]), "the key is never printed");
}
ok(!run(["add", "--dry-run"], "[]").ok && !run(["add", "--dry-run"], JSON.stringify({ file: path.join(dir, "my vpn.conf"), name: "a\nb" })).ok, "a name with a line break");
for (const bad of ["x", "../../etc", "; id"]) ok(spawnSync("python3", [tool, "up", bad]).status === 2, "only a UUID: " + bad);
fs.rmSync(dir, { recursive: true });
console.log(`${n - fails} passed, ${fails} failed`);
process.exit(fails ? 1 : 0);

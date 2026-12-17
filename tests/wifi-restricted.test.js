// node tests/wifi-restricted.test.js -- restricted Wi-Fi: the Settings switch,
// captive-portal hand-off on Wayland, enterprise (eduroam) credentials, and the
// libnm helper that never puts a password in argv.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const cp = require("child_process");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const read = f => fs.readFileSync(path.join(root, "variants/hyprland", f), "utf8");

const settings = read("settings/AequalynSettings.qml");
const service = read("plugins/wifi/WifiService.qml");
const page = read("settings/center/pages/Wifi.qml");

// -- the permission switch is one persisted setting -------------------------
for (const marker of [
    "property bool wifiAllowRestricted: false",
    "allowRestricted: root.wifiAllowRestricted",
    "root.wifiAllowRestricted = pick(w.allowRestricted, false) === true"
]) ok(settings.includes(marker), "AequalynSettings persists " + marker);

for (const marker of [
    'setting: "wifiAllowRestricted"',
    'title: "Allow restricted networks"'
]) ok(page.includes(marker), "Wi-Fi page shows " + marker);

// -- captive portals: NM's PORTAL state, opened in the default browser ------
for (const marker of [
    "import Quickshell.Networking",
    "root.connectivity === NetworkConnectivity.Portal",
    'readonly property string captivePortalUrl: "http://neverssl.com/"',
    'Quickshell.execDetached(["xdg-open", root.captivePortalUrl])',
    "function onConnectivityChanged()",
    "root.maybeOpenPortal()",
    "Networking.checkConnectivity()"
]) ok(service.includes(marker), "WifiService handles portals: " + marker);
ok(service.indexOf("function maybeOpenPortal()") < service.indexOf("target: Networking"),
    "the portal guard is defined before the connectivity watcher");
ok(service.includes("if (!root.allowRestricted || !root.portalDetected || root.portalHandled) return"),
    "auto-open needs both the switch and a fresh PORTAL transition");

for (const marker of [
    "WifiService.portalDetected",
    'text: "Open login page"',
    'text: "I\'ve signed in — check again"',
    "WifiService.recheckConnectivity()"
]) ok(page.includes(marker), "Wi-Fi page offers " + marker);

// -- enterprise networks -----------------------------------------------------
for (const marker of [
    "security === WifiSecurityType.WpaEap || security === WifiSecurityType.Wpa2Eap",
    "function connectWithEap(network, identity, password, caCert, options)",
    "root.eapProc.write(root.eapPending)",
    "stdinEnabled: true"
]) ok(service.includes(marker), "WifiService joins EAP: " + marker);
ok(service.includes("root.eapPending = JSON.stringify({"), "credentials are sent on stdin, not in the command");

for (const marker of [
    "property bool askingEnterprise: false",
    "WifiService.isEnterprise(modelData.security)",
    'placeholder: "Username, e.g. user@example.edu"',
    'placeholder: "CA certificate file (optional)"',
    "WifiService.connectWithEap(net, eapIdentity.text, password.text,",
    'text: page.askingEnterprise ? "Sign in" : "Join"'
]) ok(page.includes(marker), "Wi-Fi page offers " + marker);

// -- the helper itself -------------------------------------------------------
const helper = path.join(root, "tools/wifi/aequalyn-wifi-eap");
ok((fs.statSync(helper).mode & 0o111) !== 0, "the EAP helper is executable");
const source = read("../../tools/wifi/aequalyn-wifi-eap");
ok(source.includes("add_and_activate_connection_async"), "profile is added and activated in one call");
ok(source.includes("sys.stdin.read"), "credentials come from stdin");
ok(!source.includes("subprocess"), "the helper never spawns nmcli with a password");

const run = request => cp.spawnSync("python3", [helper], {
    input: JSON.stringify(request), encoding: "utf8", timeout: 15000
});
const valid = { ssid: "eduroam", identity: "user@example.edu", password: "s3cr3t",
    caCert: "/etc/ssl/certs/ca-certificates.crt", dryRun: true };
let r = run(valid);
ok(r.status === 0, "a valid dry run succeeds");
let payload = JSON.parse(r.stdout);
ok(payload.ok === true && payload.dryRun === true, "dry run reports what it would do");
ok(payload.settings["802-11-wireless-security"]["key-mgmt"] === "wpa-eap", "the profile uses WPA-Enterprise");
ok(JSON.stringify(payload.settings["802-1x"].eap) === '["peap"]', "the EAP method is PEAP");
ok(payload.settings["802-1x"]["phase2-auth"] === "mschapv2", "phase 2 is MSCHAPv2");
ok(payload.settings["802-1x"]["ca-cert"] === valid.caCert, "the CA certificate is passed through");
ok(!r.stdout.includes("s3cr3t"), "the dry-run output redacts the password");

r = run(Object.assign({}, valid, { caCert: "relative.pem" }));
ok(r.status !== 0 && JSON.parse(r.stdout).ok === false, "a relative CA path is rejected");

r = run(Object.assign({}, valid, { identity: "" }));
ok(r.status !== 0 && /identity/.test(JSON.parse(r.stdout).error), "an identity is required");

// -- the settings eduroam and other enterprise networks need ------------------
const dry = obj => cp.spawnSync("python3", [helper, "--dry-run"], { input: JSON.stringify(obj), encoding: "utf8" });
const base = { ssid: "eduroam", identity: "me@example.edu", password: "s3cr3t" };
let x = JSON.parse(dry({ ...base, anonymousIdentity: "anonymous@example.edu", domain: "example.edu" }).stdout).settings["802-1x"];
ok(x["anonymous-identity"] === "anonymous@example.edu", "an anonymous (outer) identity is passed through");
ok(x["domain-suffix-match"] === "example.edu", "the server's domain is checked");
ok(x["system-ca-certs"] === true, "without a CA file, the system's certificates check the server");
x = JSON.parse(dry({ ...base, eap: "ttls", phase2: "pap" }).stdout).settings["802-1x"];
ok(JSON.stringify(x.eap) === '["ttls"]' && x["phase2-auth"] === "pap", "TTLS with PAP");
r = dry({ ssid: "eduroam", identity: "me", eap: "tls", clientCert: "/c.pem", privateKey: "/k.pem", privateKeyPassword: "kp" });
x = JSON.parse(r.stdout).settings["802-1x"];
ok(x["client-cert"] === "/c.pem" && x["private-key"] === "/k.pem" && !("password" in x), "TLS signs in with a certificate, no password");
ok(!r.stdout.includes('"kp"'), "the private key's password is redacted");
ok(dry({ ...base, eap: "peap", phase2: "pap" }).status !== 0, "an inner method the outer one cannot carry is refused");
ok(dry({ ssid: "x", identity: "me", eap: "tls" }).status !== 0, "TLS without a certificate is refused");
ok(JSON.parse(dry(base).stdout).settings.connection.permissions.length === 1, "the profile belongs to the account that made it");
ok(source.includes("delete_async"), "an earlier profile for the same network is replaced, not doubled");

// -- the school's setup file, unchecked servers, old TLS, saved profiles --------
const tmp = fs.mkdtempSync(path.join(require("os").tmpdir(), "eap-"));
const setup = (type, inner, extra) => {
    const f = path.join(tmp, "x.eap-config");
    fs.writeFileSync(f, `<?xml version="1.0"?>${extra || ""}<EAPIdentityProviderList><EAPIdentityProvider><AuthenticationMethods><AuthenticationMethod>`
        + `<EAPMethod><Type>${type}</Type></EAPMethod><ServerSideCredential><CA format="X.509" encoding="base64">AAAA</CA>`
        + `<ServerID>r1.example.edu</ServerID><ServerID>r2.example.edu</ServerID></ServerSideCredential><ClientSideCredential>`
        + `<OuterIdentity>anon@example.edu</OuterIdentity></ClientSideCredential><InnerAuthenticationMethod>${inner}</InnerAuthenticationMethod>`
        + `</AuthenticationMethod></AuthenticationMethods></EAPIdentityProvider></EAPIdentityProviderList>`);
    return f;
};
x = JSON.parse(dry({ ...base, eapConfig: setup(21, "<NonEAPAuthMethod><Type>1</Type></NonEAPAuthMethod>") }).stdout).settings["802-1x"];
ok(x.eap[0] === "ttls" && x["phase2-auth"] === "pap", "a setup file gives the methods");
ok(x["domain-suffix-match"] === "r1.example.edu;r2.example.edu" && x["anonymous-identity"] === "anon@example.edu", "and the servers and outer identity");
ok(x["ca-cert"] && !x["system-ca-certs"], "and the certificates, instead of the system's");
x = JSON.parse(dry({ ...base, eapConfig: "file://" + setup(25, "<EAPMethod><Type>26</Type></EAPMethod>") }).stdout).settings["802-1x"];
ok(x.eap[0] === "peap" && x["phase2-auth"] === "mschapv2", "PEAP from a setup file given as a file:// address");
ok(dry({ ...base, eapConfig: setup(25, "", '<!DOCTYPE a [<!ENTITY b "c">]>') }).status !== 0, "a file with entities is refused");
ok(dry({ ...base, eapConfig: setup(99, "") }).status !== 0, "a file with no method we know is refused");
fs.rmSync(tmp, { recursive: true });
x = JSON.parse(dry({ ...base, noServerCheck: true, domain: "example.edu", legacyTls: true }).stdout).settings["802-1x"];
ok(!x["system-ca-certs"] && !x["domain-suffix-match"], "an unchecked server is only made when asked for");
ok(x["phase1-auth-flags"].length === 2, "old TLS versions are allowed when asked for");
x = JSON.parse(dry({ ...base, security: "wpa-eap-suite-b-192" }).stdout).settings;
ok(x["802-11-wireless-security"]["key-mgmt"] === "wpa-eap-suite-b-192", "WPA3-Enterprise");
ok(source.includes("wait_until_in("), "joined means signed in, not just started");
ok(service.includes("update: true") && service.includes("WifiSecurityType.Wpa3SuiteB192"), "saved profiles are changed through the helper");
ok(read("plugins/bar/widgets/WifiQuick.qml").includes("WifiService.isEnterprise(modelData.security)"),
    "the bar's panel sends enterprise networks to the sign-in form, never asks them a Wi-Fi password");

// -- installs link the helper on PATH (optional: sibling repos) --------------
const installer = path.join(path.dirname(root), "aequalyn/install.sh");
const apply = path.join(path.dirname(root), "aequalyn-installer/lib/apply.sh");
if (fs.existsSync(installer))
    ok(fs.readFileSync(installer, "utf8").includes("aequalyn-wifi-eap"), "install.sh links the helper");
if (fs.existsSync(apply))
    ok(((text) => text.includes("aequalyn-wifi-eap") || /quickshell\*\/tools -type f -name 'aequalyn-\*'/.test(text))(fs.readFileSync(apply, "utf8")), "the ISO installer links the helper");

console.log("wifi-restricted: " + n + " checks passed");

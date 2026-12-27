// What a notification is and what becomes of it (plugins/notifications/js/Rules.js).
const fs = require("fs"), path = require("path"), assert = require("assert"), vm = require("vm");
const root = path.join(__dirname, "..");
const file = v => fs.readFileSync(path.join(root, "variants", v, "plugins/notifications/js/Rules.js"), "utf8");
for (const v of ["niri", "labwc"]) assert.strictEqual(file(v), file("hyprland"), v + " has the same rules");
const R = { module: {} }; vm.createContext(R); vm.runInContext(file("hyprland").replace(/^\.pragma.*/m, ""), R);
const eq = (a, b, m) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b, m);

// settings: anything unknown or broken falls back
const D = R.clean(null);
assert.strictEqual(D.style, "card"); assert.strictEqual(D.width, 380); assert.strictEqual(D.group, true);
eq(D.background, []); eq(D.apps, {});
const C = R.clean({ style: "x", width: 9999, max: "3", seconds: -1, apps: { "app:a": "off", "app:b": "maybe" }, background: ["chromium", "a b", 3] });
eq([C.style, C.width, C.max, C.seconds, C.apps, C.background], ["card", 560, 5, -1, { "app:a": "off" }, ["chromium"]]);

// a website's message is the site's, not the browser's
const web = [{ name: "My Chat", slug: "chat", url: "https://www.chat.example/app" }];
const n = R.read({ appName: "Chromium", desktopEntry: "chromium", summary: "Ana", body: '<a href="https://chat.example/">chat.example</a>\n\nFish &amp; &lt;b&gt;chips&lt;/b&gt;' }, web);
eq([n.key, n.source, n.icon, n.body], ["site:chat.example", "My Chat", "aequalyn-webapp-chat", "Fish & <b>chips</b>"]);
eq([R.read({ appName: "Brave", body: "news.example\nHello" }, web)].map(x => [x.source, x.body])[0], ["news.example", "Hello"]);
eq([R.read({ appName: "Firefox", body: "Hello there. You" }, web)].map(x => [x.key, x.body])[0], ["app:firefox", "Hello there. You"]);
// an app's own message keeps its text, even when it starts like an address
eq([R.read({ appName: "Files", body: "report.pdf\nCopied" }, web)].map(x => [x.source, x.body])[0], ["Files", "report.pdf\nCopied"]);
assert.strictEqual(R.plain("a <b>b</b><br>c &#39;d&#x27; 1 < 2 <img src='x'/>"), "a b\nc 'd' 1 < 2");
assert.strictEqual(R.plain("&bogus; &#0;"), "&bogus; &#0;");

// who may pop up, and when
const cfg = p => R.clean(Object.assign({ apps: { q: "quiet", o: "off", a: "always" } }, p));
assert.strictEqual(R.decide(cfg(), "x", 1, false, 12), "show");
assert.strictEqual(R.decide(cfg(), "x", 1, true, 12), "quiet");
assert.strictEqual(R.decide(cfg(), "x", 2, true, 12), "quiet");
assert.strictEqual(R.decide(cfg({ urgent: true }), "x", 2, true, 12), "show");
assert.strictEqual(R.decide(cfg(), "a", 1, true, 12), "show");
assert.strictEqual(R.decide(cfg(), "o", 2, false, 12), "off");
assert.strictEqual(R.decide(cfg(), "q", 1, false, 12), "quiet");
const night = cfg({ hours: true, from: 22, to: 7 }), day = cfg({ hours: true, from: 9, to: 17 });
eq([21, 22, 3, 6, 7].map(h => R.decide(night, "x", 1, false, h)), ["show", "quiet", "quiet", "quiet", "show"]);
eq([8, 9, 16, 17].map(h => R.decide(day, "x", 1, false, h)), ["show", "quiet", "quiet", "show"]);

// a flood is one card, the newest sender first
const list = [["a", 5], ["b", 4], ["a", 3], ["a", 2]].map(x => ({ key: x[0], seqId: String(x[1]) }));
eq(R.group(list, true).map(g => [g.id, g.items.length]), [["a", 3], ["b", 1]]);
eq(R.group(list, false).map(g => g.id), ["5", "4", "3", "2"]);

// how long it stays
eq([R.stays(cfg(), -1, 1), R.stays(cfg(), 0, 1), R.stays(cfg(), 8000, 1), R.stays(cfg(), 8000, 2)], [5000, 0, 8000, 0]);
eq([R.stays(cfg({ seconds: 3 }), 8000, 1), R.stays(cfg({ seconds: -1 }), 8000, 1)], [3000, 0]);
// a click on a web app's message finds its window, and never the browser's or another site's
assert.strictEqual(n.webapp, "chat");
assert.strictEqual(R.read({ appName: "Brave", body: "news.example\nHello" }, web).webapp, "");
eq(["chrome-www.chat.example__app-Default", "brave-chat.example__-Default", "chromium", "chrome-my.chat.example__-Default", ""].map(i => R.isWebapp(i, "chat.example")), [true, true, false, false, false]);
assert.strictEqual(R.isWebapp("chrome-x__-Default", ""), false);
eq(["Chromium", "chrome-chat.example__-Default", "kitty", ""].map(i => R.isBrowserWindow(i, "chromium", "chat.example")), [true, true, false, false]);
console.log("notification-rules: ok");

// node tests/battery-history.test.js -- the battery's day is tallied hour by
// hour and drawn from the tally, and the charge limit's state is read from
// aequalyn-battery-limit's fields.
const assert = require("assert");
const fs = require("fs");
const path = require("path");
const load = require("./jsload.js");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const variants = ["hyprland", "niri", "labwc"];
const read = (v, f) => fs.readFileSync(path.join(root, `variants/${v}`, f), "utf8");
const H = load(path.join(root, "variants/niri/plugins/batteryHistory/BatteryHistory.js"));

// a whole hour, so the buckets below are easy to follow
const t = 1700000000 - 1700000000 % 3600;
const h = k => t + k * 3600;

// -- reading the file -------------------------------------------------------
ok(JSON.stringify(H.parseUsage('{"1700000000":{"plugged":60,"used":2,"level":80}}')) === '{"1700000000":{"plugged":60,"used":2,"level":80}}', "the tallies round-trip");
ok(JSON.stringify(H.parseUsage("not json")) === "{}", "a bad file reads as empty");
ok(JSON.stringify(H.parseUsage("[1,2]")) === "{}", "an array is not a tally");
ok(JSON.stringify(H.parseUsage("")) === "{}", "a missing file reads as empty");

// -- recording one sample ---------------------------------------------------
let hours = H.recordUsage({}, null, { at: t + 1800, plugged: false, level: 80 }, 90);
ok(hours[t].level === 80 && hours[t].plugged === 0 && hours[t].used === 0, "the first sample starts the hour");

hours = H.recordUsage(hours, { at: t + 1800, plugged: true, level: 80 }, { at: t + 1900, plugged: true, level: 80 }, 90);
ok(hours[t].plugged === 100, "a minute on external power counts 100 seconds");

hours = H.recordUsage(hours, { at: t + 1900, plugged: true, level: 80 }, { at: t + 2000, plugged: true, level: 75 }, 90);
ok(hours[t].used === 5, "a drop of 5% is 5 used");
ok(hours[t].level === 75, "the last level is kept");

hours = H.recordUsage(hours, { at: t + 2000, plugged: true, level: 75 }, { at: t + 2100, plugged: true, level: 78 }, 90);
ok(hours[t].used === 5, "charging back up adds nothing used");

// a sample spanning two hours lands in both
const across = H.recordUsage({}, { at: t + 3500, plugged: true, level: 50 }, { at: t + 3700, plugged: true, level: 50 }, 90);
ok(across[t].plugged === 100 && across[t + 3600].plugged === 100, "a sample across the hour splits");

// a suspend (a gap longer than maxGap) is not time awake, and only counts as
// plugged if it was at both ends
const slept = H.recordUsage({}, { at: t + 10, plugged: true, level: 60 }, { at: t + 1000, plugged: false, level: 60 }, 90);
ok(slept[t].plugged === 0, "no external power across a suspend that ended unplugged");
const sleptPlugged = H.recordUsage({}, { at: t + 10, plugged: true, level: 60 }, { at: t + 1000, plugged: true, level: 60 }, 90);
ok(sleptPlugged[t].plugged === 990, "external power across a suspend that stayed plugged");

// hours older than the day are dropped
const old = { [t - 24 * 3600]: { plugged: 10, used: 1, level: 40 }, [t - 3600]: { plugged: 20, used: 2, level: 50 } };
const pruned = H.recordUsage(old, null, { at: t + 10, plugged: false, level: 49 }, 90);
ok(pruned[t - 24 * 3600] === undefined, "an hour older than 24 is dropped");
ok(pruned[t - 3600] !== undefined, "the rest of the day stays");

// -- when it is worth a write ----------------------------------------------
const now = { at: t + 1800, plugged: false, level: 80 };
ok(H.shouldSaveUsage(0, -1, now, false) === true, "the first save always happens");
ok(H.shouldSaveUsage(t + 1700, 80, now, false) === false, "nothing changed, nothing written");
ok(H.shouldSaveUsage(t + 1700, 80.5, now, false) === false, "a half point is not a whole one");
ok(H.shouldSaveUsage(t + 1700, 79, now, false) === true, "a whole point is written");
ok(H.shouldSaveUsage(t - 100, 80, now, false) === true, "a new hour is written");
ok(H.shouldSaveUsage(t + 1800 - 300, 80, now, false) === true, "five minutes is written");
ok(H.shouldSaveUsage(t + 1799, 80, now, true) === true, "a forced save happens");

// -- drawing the day --------------------------------------------------------
const chart = H.usageChart({
    [h(-2)]: { plugged: 600, used: 2, level: 60 },
    [h(-1)]: { plugged: 1200, used: 3, level: 40 },
    [h(0)]: { plugged: 60, used: 1, level: 30 }
}, t + 1800);
ok(chart.columns.length === 24, "a day is 24 columns");
ok(chart.columns[23].start === t, "the last column is this hour");
ok(chart.columns[21].level === 60 && chart.columns[22].level === 40 && chart.columns[23].level === 30, "measured hours keep their level");
ok(chart.columns[22].change === -20, "the change is against the hour before");
ok(chart.plugged === 1860, "external power adds up");
ok(chart.used === 6, "used adds up");

const gap = H.usageChart({ [h(-2)]: { level: 60 }, [h(0)]: { level: 30 } }, t + 1800);
ok(gap.columns[21].measured === true && gap.columns[23].measured === true, "the ends are measured");
ok(gap.columns[22].measured === false && gap.columns[22].level === 45, "the hour between sits on the line, unmeasured");
ok(gap.columns[20].level === -1, "nothing before the first reading is made up");

// -- the charge limit's fields ---------------------------------------------
const fields = H.parseFields("state\ton\nsupported\t1\nmode\tthreshold\nend\t80\nstart\t75\n");
ok(fields.state === "on" && fields.supported === "1" && fields.mode === "threshold", "the fields are read");
ok(fields.end === "80" && fields.start === "75", "the numbers are read");
ok(Object.keys(H.parseFields("")).length === 0, "empty output is no fields");

ok(H.limitFraction({ mode: "threshold", end: "80" }) === 0.8, "the limit marks 80% of the bar");
ok(H.limitFraction({ mode: "firmware", end: "80" }) === 0, "a firmware limit has no number to mark");
ok(H.limitFraction({ mode: "threshold", end: "100" }) === 0, "a limit at 100 marks nothing");
ok(H.limitFraction({}) === 0, "no fields marks nothing");
ok(H.limitHeld("on") === true && H.limitHeld("once") === true && H.limitHeld("off") === false && H.limitHeld("") === false, "held is on or once");

// -- the wiring, the same in every variant -----------------------------------
for (const v of variants) {
    const quick = read(v, "plugins/bar/widgets/BatteryQuick.qml");
    for (const marker of [
        '"aequalyn-battery-limit", "status", "--shell"',
        '"aequalyn-battery-limit", mode',
        "History.usageChart",
        "History.parseFields",
        "usage.json"
    ]) ok(quick.includes(marker), `${v}: the battery panel wires ${marker}`);

    ok(read(v, "Plugins.js").includes('{ id: "batteryHistory"'), `${v}: the history plugin is registered`);
    ok(read(v, "PluginInfo.js").includes("batteryHistory:"), `${v}: the history plugin has its card`);
    ok(read(v, "settings/AequalynSettings.qml").includes('"batteryHistory"'), `${v}: the history plugin is turned on once for existing settings`);
    ok(fs.existsSync(path.join(root, `variants/${v}/plugins/batteryHistory/BatteryHistory.qml`)), `${v}: the history plugin has its entry`);
}

// the trees are authored separately; this feature is the same in each
const models = variants.map(v => read(v, "plugins/batteryHistory/BatteryHistory.js"));
ok(models.every(m => m === models[0]), "the history model is the same in every variant");
const recorders = variants.map(v => read(v, "plugins/batteryHistory/BatteryHistory.qml"));
ok(recorders.every(m => m === recorders[0]), "the history recorder is the same in every variant");

console.log(`battery history: ${n} checks passed`);

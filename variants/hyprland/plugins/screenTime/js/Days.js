.pragma library

// Screen time kept a day at a time: { apps: { id: seconds }, hours: [24 × seconds] }.
function day(raw) {
    var d = raw && typeof raw === "object" ? raw : {}, out = { apps: {}, hours: [] };
    if (d.apps && typeof d.apps === "object") for (var k in d.apps) if (d.apps[k] > 0 && isFinite(d.apps[k])) out.apps[k] = Number(d.apps[k]);
    for (var i = 0; i < 24; i++) { var h = Array.isArray(d.hours) ? Number(d.hours[i]) : 0; out.hours.push(h > 0 ? Math.min(3600, h) : 0); }
    return out;
}
function add(d, app, hour, secs) {
    var out = day(d);
    out.apps[app] = (out.apps[app] || 0) + secs;
    out.hours[hour] = Math.min(3600, out.hours[hour] + secs);
    return out;
}
function total(d) { var n = 0; for (var k in d.apps) n += d.apps[k]; return n; }
function name(date) {
    function two(n) { return (n < 10 ? "0" : "") + n; }
    return date.getFullYear() + "-" + two(date.getMonth() + 1) + "-" + two(date.getDate());
}
// the last n days' names, oldest first
function last(now, n) {
    var out = [];
    for (var i = n - 1; i >= 0; i--) out.push(name(new Date(now.getFullYear(), now.getMonth(), now.getDate() - i, 12)));
    return out;
}
// all: { name: day } -> what the panel shows: the bars, the apps (most first) and the sum
function sum(all, names) {
    var apps = {}, bars = [];
    names.forEach(function(n) { var d = day(all[n]); bars.push(total(d)); for (var k in d.apps) apps[k] = (apps[k] || 0) + d.apps[k]; });
    if (names.length === 1) bars = day(all[names[0]]).hours;
    var list = Object.keys(apps).map(function(k) { return { id: k, secs: apps[k] }; }).sort(function(a, b) { return b.secs - a.secs; });
    return { bars: bars, apps: list, total: list.reduce(function(n, a) { return n + a.secs; }, 0) };
}
// kept days: no older than `keep` days
function prune(all, now, keep) {
    var from = last(now, keep)[0], out = {};
    for (var k in all) if (/^\d{4}-\d\d-\d\d$/.test(k) && k >= from) out[k] = day(all[k]);
    return out;
}

.pragma library

// What each version brought that is worth a look, newest first: shown once after the update to it
// (WhatsNew.qml). Three or four things at most, each with what shows it: `call`, over IPC, and
// `plugin` when it belongs to one, which can then be turned on from here.
var list = [
    { version: "0.2.6.0", items: [
        { icon: "\u{F024B}", title: "Folders on the dock", text: "Hold an app over another for a moment and let go: they share a folder. Right-click an app to glue it to the one beside it, so one click opens both." },
        { icon: "\u{F00ED}", title: "Your events under the clock", text: "Add your calendar, and it reminds you before each event, with a button to join the call.", call: ["aequalyn", "reveal", "clock", "Calendars"] },
        { icon: "\u{F0208}", title: "Keep an eye on a window", text: "A small live view of any part of a window stays on top: a download, a match, a render.", plugin: "pinView", call: ["pinView", "toggle"] },
        { icon: "\u{F00E2}", title: "Files that put themselves away", text: "You say which folder, which files and where to. It can show you first, and take it back.", plugin: "tidy", call: ["store", "plugin", "tidy"] },
        { icon: "\u{F129E}", title: "Plug something in, get a card", text: "Open it, bring over its new photos, or eject it safely.", plugin: "plugged" }
    ] }
]

// A.B.C.D, with or without a hotfix "-N": below, equal or above
function compare(a, b) {
    var p = function (v) { return String(v || "").trim().replace(/^v/, "").split(/[.-]/).map(Number).concat([0, 0, 0, 0, 0]).slice(0, 5); };
    var x = p(a), y = p(b);
    for (var i = 0; i < 5; i++) if (x[i] !== y[i]) return x[i] < y[i] ? -1 : 1;
    return 0;
}
// what came after `seen`, up to the version that is here
function since(seen, now) {
    var out = [];
    list.forEach(function (v) { if (compare(v.version, seen) > 0 && compare(v.version, now) <= 0) out = out.concat(v.items); });
    return out.slice(0, 6);
}

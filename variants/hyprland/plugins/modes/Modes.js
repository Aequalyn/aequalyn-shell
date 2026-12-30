.pragma library

// The modes and what each starts with; what you change is kept over it (Modes.qml).
var list = [
    { id: "work", icon: "\u{F00D6}", name: "Work", dnd: true, awake: false, power: "" },
    { id: "personal", icon: "\u{F0004}", name: "Personal", dnd: false, awake: false, power: "" },
    { id: "gaming", icon: "\u{F0297}", name: "Gaming", dnd: true, awake: true, power: "performance" },
    { id: "sleep", icon: "\u{F04B2}", name: "Sleep", dnd: true, awake: false, power: "saver" }
];
function of(id, own) {
    var m = list.find(function(x) { return x.id === id; });
    if (!m) return null;
    var o = own && typeof own === "object" ? own : {};
    return Object.assign({ wallpaper: "" }, m, o, { id: m.id, icon: m.icon, name: m.name });
}

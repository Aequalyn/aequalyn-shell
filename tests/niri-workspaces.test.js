// node tests/niri-workspaces.test.js -- niri's bar keeps fixed numbered
// workspaces: niri prunes empty workspaces and only keeps one after the last,
// so the slots are workspaces named 1..N (a named one is never pruned). The
// same label styles as Hyprland's bar apply, and the slot manager speaks only
// niri's own IPC.
const assert = require("assert");
const fs = require("fs");
const path = require("path");

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };
const root = path.join(__dirname, "..");
const read = f => fs.readFileSync(path.join(root, "variants/niri", f), "utf8");

const svc = read("plugins/compositor/NiriService.qml");
const ws = read("plugins/bar/widgets/Workspaces.qml");
const barSettings = read("settings/center/pages/Bar.qml");

// the slot manager: named slots, made and trimmed in order, over niri's IPC
for (const marker of [
    "function ensureSlots(output, upto, focus)",
    "function trimSlots(output, upto)",
    "function slotWorkspace(output, slot)",
    "function slotNumber(w)",
    "function slotOccupied(w)",
    "function slotStart()",
    "function slotFinish()",
    "function stepSlots()",
    "root.slotOrigin = root.focusedWorkspace",
    "root.slotOriginMonitor = String(root.focusedMonitor",
    "Timer {\n        id: slotPump\n        interval: 180",
    "Action: { FocusWorkspaceDown: {} }",
    "Action: { SetWorkspaceName: { name: String(name) } }",
    "Action: { UnsetWorkspaceName: {} }",
    "Action: { FocusMonitor: { output: String(output) } }",
    "function slot(output: string, n: int): string",
    "root.slotThenFocus = { output: output, slot: n }"
]) ok(svc.includes(marker), "NiriService has " + marker);
ok(!svc.includes("Hyprland."), "the slot manager uses no Hyprland API");

// the bar: one pill per slot, the settings' styles, a click makes a missing one
for (const marker of [
    "NiriService.ensureSlots(barOutput, n, false)",
    "NiriService.trimSlots(barOutput, n)",
    "onWorkspaceCountChanged",
    "const bySlot = ({})",
    "NiriService.slotNumber(w)",
    "NiriService.ensureSlots(outName, s, true)",
    "AequalynSettings.workspaceLabelStyle",
    "AequalynSettings.workspaceCount",
    "AequalynSettings.workspaceShowEmpty",
    "page.labelFor(Number(modelData.slot))",
    '"roman"',
    '"japanese"',
    '"symbols"',
    "waitForWorkspaces.start()"
]) ok(ws.includes(marker), "Workspaces has " + marker);

// the same three choices Hyprland's Bar page offers
for (const marker of [
    'setting: "workspaceCount"',
    'setting: "workspaceLabelStyle"',
    'setting: "workspaceShowEmpty"',
    '{ key: "roman", label: "I  II  III  IV  V — Roman" }',
    '{ key: "japanese", label: "一  二  三  四  五 — Japanese" }',
    '{ key: "symbols", label: "●  ◆  ▲  ■  ★ — Symbols" }'
]) ok(barSettings.includes(marker), "the Bar page offers " + marker);

console.log("niri workspaces: " + n + " ok");

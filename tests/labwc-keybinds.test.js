// node tests/labwc-keybinds.test.js -- the labwc keybinds page reads rc.xml:
// every <keybind> becomes a labelled, grouped row with a readable chord.
const assert = require("assert");
const path = require("path");
const load = require("./jsload.js");
const B = load(path.join(__dirname, "../variants/labwc/plugins/keybinds/js/LabwcBinds.js"));

let n = 0;
const ok = (c, msg) => { assert.ok(c, msg); n++; };

const RC = `<?xml version="1.0"?>
<labwc_config>
  <keyboard>
    <keybind key="W-Return">
      <action name="Execute" command="kitty" />
    </keybind>
    <keybind key="W-A-k">
      <action name="Execute" command="aequalyn-qs-ipc call aequalyn page keybinds" />
    </keybind>
    <keybind key="W-q">
      <action name="Close" />
    </keybind>
    <keybind key="W-1">
      <action name="GoToDesktop" to="1" />
    </keybind>
    <keybind key="W-S-1">
      <action name="SendToDesktop" to="1" follow="no" />
    </keybind>
    <keybind key="Print">
      <action name="Execute" command="grim -g &quot;$(slurp)&quot; - | wl-copy" />
    </keybind>
    <keybind key="XF86AudioRaiseVolume">
      <action name="Execute" command="wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+" />
    </keybind>
  </keyboard>
</labwc_config>`;

const c = B.catalog(RC);
ok(c.binds.length === 7, "every keybind is in the catalogue (" + c.binds.length + ")");
ok(c.groups.length === 5, "the groups the page shows are there (" + c.groups.length + ")");

const byKey = {};
for (const b of c.binds) byKey[b.keys] = b;
ok(byKey["W-Return"].label === "Terminal", "an app command gets a plain name");
ok(byKey["W-Return"].chord === "Super + Enter", "a chord is written for people");
ok(byKey["W-Return"].group === "apps" && byKey["W-Return"].action === "kitty", "the command and group travel with the row");
ok(byKey["W-A-k"].label.indexOf("Settings") >= 0, "an IPC command is named, not left as a raw command");
ok(byKey["W-q"].label === "Close window" && byKey["W-q"].group === "windows", "labwc's own actions are named too");
ok(byKey["W-1"].label === "Go to workspace 1" && byKey["W-1"].group === "workspaces", "a desktop key is a workspace key");
ok(byKey["W-S-1"].label === "Move window to workspace 1", "a send key is a workspace move");
ok(byKey["Print"].group === "shots", "a screenshot command is grouped with the shots");
ok(byKey["XF86AudioRaiseVolume"].chord === "volume up" && byKey["XF86AudioRaiseVolume"].group === "media", "a media key is readable and grouped");
ok(byKey["Print"].action.indexOf('"$(slurp)"') >= 0, "escaped XML quotes come back as quotes");
ok(B.chordText("W-C-S-Space") === "Super + Ctrl + Shift + Space", "several modifiers in their written order");

// ---- edits written back into rc.xml -------------------------------------------------
ok(B.toLabwcKey("Super + Alt + k") === "W-A-k", "a readable chord becomes labwc syntax");
ok(B.toLabwcKey("W-A-k") === "W-A-k", "labwc syntax is left alone");
ok(B.toLabwcKey("Ctrl + Shift + Enter") === "C-S-Return", "words map back to key names");
ok(byKey["W-Return"].execute === true, "an Execute bind is marked as editable as a command");
ok(byKey["W-q"].execute === false, "a labwc action is not a command");

const EDITED = RC.replace(
    '<keybind key="W-Return">\n      <action name="Execute" command="kitty" />\n    </keybind>',
    '<!-- aequalyn: id="W-Return" label="My terminal" -->\n' +
    '    <keybind key="W-A-Return">\n      <action name="Execute" command="kitty --class term" />\n    </keybind>');
const e = B.catalog(EDITED);
const edited = e.binds.find(b => b.id === "W-Return");
ok(!!edited, "an edited bind keeps its original id");
ok(edited.keys === "W-A-Return" && edited.chord === "Super + Alt + Enter", "its new key is shown");
ok(edited.label === "My terminal", "its description comes from the marker");
ok(edited.action === "kitty --class term", "its command comes from the file");

console.log("labwc keybinds: " + n + " ok");

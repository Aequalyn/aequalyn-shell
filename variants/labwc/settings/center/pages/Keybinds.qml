// Keyboard shortcuts on labwc: the keys in rc.xml, with an editor that writes
// your own key, description and command back through keybinds-sync.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "root:/plugins/keybinds"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Keyboard shortcuts"
    plugin: "keybinds"
    readonly property var svc: KeybindsHost.svc

    property string query: ""
    property string editing: ""
    property string editKeys: ""
    property string editLabel: ""
    property string editCommand: ""
    property string editNote: ""

    sub: !svc ? "Keyboard shortcuts is turned off. Turn it on above to see the keys."
              : Tr.t("%1 keys from labwc's rc.xml. Click Edit to change one.", [svc.binds.length])

    function shows(b): bool {
        const q = page.query.trim().toLowerCase();
        if (q === "") return true;
        return (String(b.label || "") + " " + String(b.chord || "") + " "
                + String(b.action || "")).toLowerCase().indexOf(q) >= 0;
    }
    readonly property var shownGroups: {
        const out = [];
        if (!page.svc) return out;
        const groups = page.svc.groups || [];
        for (let g = 0; g < groups.length; g++) {
            const items = groups[g].binds.filter(page.shows);
            if (items.length > 0)
                out.push({ key: groups[g].key, title: groups[g].title,
                           hint: groups[g].hint, binds: items });
        }
        return out;
    }
    readonly property int shownCount: {
        let n = 0;
        for (let g = 0; g < page.shownGroups.length; g++) n += page.shownGroups[g].binds.length;
        return n;
    }
    readonly property int editedCount: {
        if (!page.svc) return 0;
        let n = 0;
        for (let i = 0; i < page.svc.binds.length; i++) {
            const b = page.svc.binds[i];
            if (b.id && b.id !== b.keys) n++;
        }
        return n;
    }

    function startEdit(b) {
        if (!page.svc) return;
        page.editing = b.id || b.keys;
        page.editKeys = b.keys;
        page.editLabel = b.label || "";
        page.editCommand = b.execute ? (b.action || "") : "";
        page.editNote = b.execute ? "" : "This key runs a labwc action. Giving it a command turns it into an Execute keybind.";
    }
    function cancelEdit() {
        page.editing = "";
        page.editNote = "";
    }
    function saveEdit() {
        if (!page.svc || page.editing === "") return;
        const note = page.svc.update(page.editing, page.editKeys, page.editLabel, page.editCommand);
        if (note !== "ok") { page.editNote = note; return }
        page.editNote = "Saved. Labwc is reloading its keys.";
        page.editing = "";
    }

    CcNote {
        visible: !!page.svc && !!page.svc.lastError
        text: Tr.t("Could not apply the change: %1", [page.svc.lastError])
    }

    RowLayout {
        visible: !!page.svc
        Layout.fillWidth: true
        spacing: 10
        CcField {
            Layout.fillWidth: true
            placeholder: "Find a shortcut"
            text: page.query
            onTextChanged: page.query = text
        }
        Text {
            visible: page.query.trim() !== ""
            text: Tr.t(page.shownCount === 1 ? "%1 match" : "%1 matches", [page.shownCount])
            color: Cc.theme.textMuted
            font.family: Cc.sans
            font.pixelSize: Cc.hintSize
        }
    }

    // ---- the editor ------------------------------------------------------------------
    CcSection {
        visible: page.editing !== ""
        title: "Edit this shortcut"
        hint: "Keys may be written labwc-style (W-A-k) or in words (Super + Alt + K)."

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcField {
                Layout.preferredWidth: 170
                placeholder: "Keys"
                text: page.editKeys
                onTextChanged: page.editKeys = text
            }
            CcField {
                Layout.fillWidth: true
                placeholder: "Description"
                text: page.editLabel
                onTextChanged: page.editLabel = text
            }
            CcField {
                Layout.fillWidth: true
                placeholder: "Command"
                text: page.editCommand
                onTextChanged: page.editCommand = text
            }
        }
        Text {
            visible: page.editNote !== ""
            text: Tr.maybe(page.editNote)
            color: Cc.theme.textMuted
            font.family: Cc.sans
            font.pixelSize: Cc.hintSize
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            Layout.topMargin: 4
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcButton { text: "Save"; icon: "\u{F0C7}"; primary: true; onClicked: page.saveEdit() }
            CcButton {
                text: "Reset to default"
                icon: "\u{F0450}"
                onClicked: {
                    if (!page.svc) return;
                    page.svc.resetBind(page.editing);
                    page.cancelEdit();
                }
            }
            CcButton { text: "Cancel"; onClicked: page.cancelEdit() }
        }
    }

    CcNote {
        visible: !!page.svc && !page.svc.ready
        text: "Reading ~/.config/labwc/rc.xml…"
    }

    Repeater {
        model: page.shownGroups
        delegate: CcSection {
            required property var modelData
            title: modelData.title
            hint: modelData.hint
            Repeater {
                model: modelData.binds
                delegate: CcRow {
                    required property var modelData
                    readonly property bool mine: !!modelData.id && modelData.id !== modelData.keys
                    icon: "\u{F030C}"
                    title: modelData.label
                    sub: modelData.chord + "   ·   " + modelData.action
                        + (mine ? "   ·   yours" : "")
                    clickable: !!page.svc
                    action: "Edit"
                    highlight: page.editing === (modelData.id || modelData.keys)
                    onActivated: page.startEdit(modelData)
                    onClicked: page.startEdit(modelData)
                }
            }
        }
    }

    CcMore {
        visible: !!page.svc && page.editedCount > 0
        title: "Start over"
        CcNote { text: "Every key back to how Aequalyn ships it, and your descriptions and commands gone." }
        CcButton {
            text: "Take every key back"
            icon: "\u{F0450}"
            danger: true
            onClicked: { if (page.svc) { page.svc.resetAll(); page.cancelEdit() } }
        }
    }

    CcSection {
        title: "The config file"
        hint: "Your edits are written into rc.xml; reload after editing it by hand."
        CcRow {
            icon: "\u{F0E09}"
            title: "Open the labwc config folder"
            sub: page.svc ? page.svc.dir : ""
            action: "Open"
            onActivated: Cc.run(["gio", "open", page.svc.dir])
        }
        CcRow {
            icon: "\u{F0459}"
            title: "Apply the keys now"
            sub: "Reload labwc after editing rc.xml by hand."
            action: "Reload"
            onActivated: page.svc.run(["reload"])
        }
    }
}

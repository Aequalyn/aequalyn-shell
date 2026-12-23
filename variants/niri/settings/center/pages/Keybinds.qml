// Keyboard shortcuts on niri: the generated keys.kdl and the person's
// user-keys.kdl, translated into the same labelled groups the Hyprland page
// shows. Editing a bind means editing the KDL; the helper's reload applies it.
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

    sub: !svc ? "Keyboard shortcuts is turned off. Turn it on above to see the keys."
              : Tr.t("%1 keys from niri's KDL, shown with Aequalyn's names.", [svc.binds.length])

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
    property string query: ""

    CcNote {
        visible: !!page.svc && !page.svc.ready
        text: "Reading ~/.config/niri/aequalyn/keys.kdl and user-keys.kdl…"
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
                    icon: "\u{F030C}"
                    title: modelData.label
                    sub: modelData.chord + "   ·   " + modelData.action
                        + (modelData.source === "Yours" ? "   ·   yours" : "")
                }
            }
        }
    }

    CcSection {
        title: "The KDL files"
        hint: "Generated keys live in keys.kdl; aequalyn-niri-binds keeps your own in user-keys.kdl."
        CcRow {
            icon: "\u{F0E09}"
            title: "Open the niri config folder"
            sub: page.svc ? page.svc.dir : ""
            action: "Open"
            onActivated: Cc.run(["gio", "open", page.svc.dir])
        }
        CcRow {
            icon: "\u{F0459}"
            title: "Apply the keys now"
            sub: "Reload niri after editing user-keys.kdl."
            action: "Reload"
            onActivated: page.svc.run(["reload"])
        }
    }
}

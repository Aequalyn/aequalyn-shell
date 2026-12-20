// Right-click desktop menu (context menu) for Hyprland: off until turned on here; then its items:
// reorder, edit label + command, add, remove, separators. Kept in settings.json desktopMenu
// (enabled, items); drawn by plugins/desktopMenu/DesktopMenu.qml in the panel look
// (Atelier -> Panels -> Context menu).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."

CcPage {
    id: page
    title: "Context menu"
    sub: "Right-click desktop menu items: reorder, edit, add, remove."

    readonly property var cfg: AequalynSettings.desktopMenuCfg || ({})
    readonly property var _defaultItems: [
        {"label":"Terminal","command":"kitty","separator":false},
        {"label":"Files","command":"nautilus --new-window","separator":false},
        {"label":"Browser","command":"aequalyn-browser","separator":false},
        {"separator":true},
        {"label":"App launcher","command":"aequalyn-qs-ipc call launcher toggle","separator":false},
        {"label":"Control center","command":"aequalyn-qs-ipc call aequalyn settings","separator":false},
        {"label":"Themes","command":"aequalyn-qs-ipc call atelier toggle themes","separator":false},
        {"label":"Wallpapers","command":"aequalyn-qs-ipc call atelier toggle wallpapers","separator":false},
        {"label":"Screenshot region","command":"aequalyn-screenshot region-clip","separator":false},
        {"separator":true},
        {"label":"Arrange screens","command":"aequalyn-qs-ipc call monitors toggle","separator":false},
        {"label":"Keyboard shortcuts","command":"aequalyn-qs-ipc call aequalyn page keybinds","separator":false},
        {"separator":true},
        {"label":"Reload Hyprland","command":"hyprctl reload","separator":false},
        {"label":"Log out","command":"aequalyn-logout","separator":false}
    ]
    readonly property bool on: page.cfg.enabled === true
    readonly property var ctxItems: Array.isArray(page.cfg.items) && page.cfg.items.length ? page.cfg.items : page._defaultItems
    function setItems(arr) { AequalynSettings.setIn("desktopMenu", "items", arr) }

    // off by default: the desktop takes no click until this is on
    CcSection {
        title: "Right-click menu"
        CcToggle {
            title: "Desktop right-click menu"
            sub: "A right click on the desktop opens this menu, in the look Atelier gives it (Panels: Context menu)."
            checked: page.on
            onToggled: v => AequalynSettings.setIn("desktopMenu", "enabled", v)
        }
    }

    // current items: each editable (label + command) with reorder + remove
    Repeater {
        model: page.on ? page.ctxItems : []
        delegate: CcSection {
            required property var modelData
            required property int index
            title: (modelData.separator ? "— separator —" : (modelData.label || "(item)")) + "  (" + (index+1) + ")"
            hint: modelData.separator ? "" : (modelData.command || "")
            // reorder + type toggles
            RowLayout { Layout.fillWidth: true
                CcButton { text: "\u2191"; onClicked: {
                    var a = page.ctxItems.slice(); if (index > 0) { var t = a[index-1]; a[index-1] = a[index]; a[index] = t; page.setItems(a) }
                } }
                CcButton { text: "\u2193"; onClicked: {
                    var a = page.ctxItems.slice(); if (index < a.length-1) { var t = a[index+1]; a[index+1] = a[index]; a[index] = t; page.setItems(a) }
                } }
                CcButton { text: modelData.separator ? "make item" : "make sep"; onClicked: {
                    var a = page.ctxItems.slice(); a[index] = Object.assign({}, a[index], { separator: !modelData.separator }); page.setItems(a)
                } }
                CcButton { text: "remove"; danger: true; onClicked: {
                    var a = page.ctxItems.slice(); a.splice(index,1); page.setItems(a)
                } }
            }
            // edit label
            CcField { Layout.fillWidth: true; placeholder: "Label"; text: modelData.label || ""
                onAccepted: {
                    if (text.trim() === "") return
                    var a = page.ctxItems.slice(); a[index] = Object.assign({}, a[index], { label: text.trim() }); page.setItems(a)
                } }
            // edit command
            CcField { Layout.fillWidth: true; placeholder: "command"; text: modelData.command || ""
                onAccepted: {
                    var a = page.ctxItems.slice(); a[index] = Object.assign({}, a[index], { command: text.trim() }); page.setItems(a)
                } }
        }
    }

    // add new
    CcSection { visible: page.on; title: "Add item"
        RowLayout { Layout.fillWidth: true
            CcField { id: newLabel; Layout.fillWidth: true; placeholder: "Label" }
            CcField { id: newCmd; Layout.fillWidth: true; placeholder: "command" }
            CcButton { text: "Add"; primary: true; onClicked: {
                if (newLabel.text.trim() === "") return
                var a = page.ctxItems.slice(); a.unshift({ label: newLabel.text.trim(), command: newCmd.text.trim(), separator: false }); page.setItems(a)
                newLabel.text = ""; newCmd.text = ""
            } }
        }
    }
    CcSection { visible: page.on; title: "Add separator"
        CcButton { text: "Add separator"; onClicked: { var a = page.ctxItems.slice(); a.unshift({ separator: true }); page.setItems(a) } }
    }
}

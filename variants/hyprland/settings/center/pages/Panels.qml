// Panels: how every panel looks (its corners, how see-through, its border), all at once,
// or one kind of panel on its own. The style lives in settings.json, "panelLook".
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Panels"
    sub: "How panels look: all of them at once, or one kind on its own."

    // which panels the controls below change: "all", or one family
    property string family: "all"
    readonly property var families: [
        { key: "all", label: "All panels" },
        { key: "quick", label: "Quick panel" },
        { key: "widgets", label: "Bar widget panels" },
        { key: "cc", label: "Control Center" },
        { key: "store", label: "Store" },
        { key: "keybinds", label: "Keybinds" },
        { key: "welcome", label: "Welcome" },
        { key: "installer", label: "Installer" }
    ]
    readonly property var cur: AequalynSettings.panelStyle(page.family === "all" ? null : page.family)
    readonly property var own: (AequalynSettings.panelLookCfg || {})[page.family] || ({})
    readonly property bool hasOwn: page.family !== "all" && Object.keys(page.own).length > 0
    function set(key, value) { AequalynSettings.setPanelLook(page.family, key, value); }

    CcSection {
        title: "Which panels"
        hint: "All panels share one look; a kind of panel set on its own keeps what you change for it."
        CcSegments {
            options: page.families
            current: page.family
            onChosen: key => page.family = key
        }
    }

    CcSection {
        title: "Shape"
        CcSlider {
            title: "Corners"
            from: 0; to: 32; step: 1; unit: " px"
            value: page.cur.radius
            onCommitted: v => page.set("radius", v)
        }
        CcSlider {
            title: "Opacity"
            from: 40; to: 100; step: 5; unit: "%"
            value: page.cur.opacity
            onCommitted: v => page.set("opacity", v)
        }
    }

    CcSection {
        title: "Border"
        CcSegments {
            options: [{ key: "none", label: "None" }, { key: "subtle", label: "Subtle" }, { key: "accent", label: "Accent" }]
            current: page.cur.border
            onChosen: key => page.set("border", key)
        }
        CcSlider {
            visible: page.cur.border !== "none"
            title: "Width"
            from: 1; to: 4; step: 1; unit: " px"
            value: page.cur.borderWidth
            onCommitted: v => page.set("borderWidth", v)
        }
    }

    CcRow {
        visible: page.hasOwn
        icon: "\u{F0450}"
        title: "It has a look of its own"
        sub: "Back to the look all panels share."
        action: "Use the shared look"
        onActivated: { for (const k of Object.keys(page.own)) page.set(k, null); }
    }
}

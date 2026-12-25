// Panels: how every panel looks, the way the bar and the docks do (ends, surface, lines,
// ornaments, fill, border and shadow, the Atelier's StyleEditor), plus its corners and
// opacity: all at once, or one kind of panel on its own. The style lives in settings.json, "panelLook".
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."
import "root:/i18n"
import "root:/plugins/atelier"
import "root:/style/Colors.js" as Colors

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
        { key: "launchers", label: "Launchers" },
        { key: "notifications", label: "Notifications" },
        { key: "osd", label: "On-screen display" },
        { key: "power", label: "Power menu" },
        { key: "contextmenu", label: "Context menu" },
        { key: "dialogs", label: "Dialogs" },
        { key: "cc", label: "Control Center" },
        { key: "store", label: "Store" },
        { key: "keybinds", label: "Keybinds" },
        { key: "welcome", label: "Welcome" },
        { key: "installer", label: "Installer" },
        { key: "live", label: "Updates and installs" }
    ].filter(f => f.key !== "contextmenu" || (AequalynSettings.desktopMenuCfg || {}).enabled === true)   // the desktop menu's, while it is on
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
        visible: page.family === "live"
        title: "The updates and installs window"
        CcToggle {
            title: "Follow the panels' look"
            sub: "Off: a plain frame, whatever is set below."
            setting: "livePanelLook"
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
        CcSlider {
            title: "Surface opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.cur.surfaceOpacity
            onCommitted: v => page.set("surfaceOpacity", v)
        }
        CcSlider {
            title: "Lines and border opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.cur.linesOpacity
            onCommitted: v => page.set("linesOpacity", v)
        }
        CcSlider {
            title: "Ornament opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.cur.ornamentOpacity
            onCommitted: v => page.set("ornamentOpacity", v)
        }
    }

    CcSection {
        title: "Every part"
        hint: "Ends, surface, lines, ornaments, fill, border and shadow, as the bar and the docks have them."
        StyleEditor {
            Layout.fillWidth: true
            theme: Cc.theme
            look: page.cur
            pal: Colors.fromTheme(Cc.theme)
            onChanged: changes => { for (const k in changes) page.set(k, changes[k]); }
        }
    }

    CcSection {
        title: "Live looks"
        hint: "Lines, surfaces and ornaments that move, chosen under Live in Every part: here, for the bar, for each dock, for Aequalyn FM and for the gaming console."
        CcToggle {
            title: "Let looks move"
            sub: "Off: everything is still, and what you chose is kept."
            setting: "liveStyles"
        }
        CcNote { text: "They rest by themselves while an app fills the screen." }
    }
    CcSection {
        visible: AequalynSettings.liveStyles
        title: "Live looks on battery"
        hint: "Fewer pictures a second use less of it."
        CcChoice {
            options: [{ key: "same", label: "The same" }, { key: "slow", label: "Fewer pictures" }, { key: "still", label: "Still" }]
            current: AequalynSettings.liveBattery
            onChosen: key => AequalynSettings.apply("liveBattery", key)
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

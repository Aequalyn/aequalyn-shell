// Gaming console: what the gaming session's screen wears. Its look and its colors follow the
// panels, the bar, a dock or the theme, or are its own (settings.json, "console" and, for a
// look of its own, "panelLook" -> "console"). The session itself is picked at the login screen;
// what is set here, from any desktop, is there the next time it starts, or at once when it is on.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."
import "root:/i18n"
import "root:/plugins/atelier"
import "root:/style/Colors.js" as Colors
import "root:/style/ConsoleLook.js" as ConsoleLook

CcPage {
    id: page
    title: "Gaming console"
    sub: "How the Aequalyn Gaming session looks: like the rest of your desktop, or its own way."

    readonly property var cfg: AequalynSettings.consoleCfg
    readonly property var own: ConsoleLook.withExtras(AequalynSettings.panelStyle("console"), (AequalynSettings.panelLookCfg || {}).console)
    function set(key, value) { AequalynSettings.setConsole(key, value) }

    CcSection {
        title: "Look"
        hint: "The shape, surface, lines and shadow of its cards."
        CcChoice {
            options: [{ key: "panels", label: "Like the panels" }, { key: "bar", label: "Like the bar" },
                      { key: "dock", label: "Like the first dock" }, { key: "own", label: "Its own" }]
            current: page.cfg.look
            onChosen: k => page.set("look", k)
        }
    }
    CcSection {
        visible: page.cfg.look === "own"
        title: "A look of its own"
        hint: "It starts from the look all panels share; what you change here is the console's alone."
        CcSlider {
            title: "Corners"
            from: 0; to: 32; step: 1; unit: " px"
            value: page.own.radius
            onCommitted: v => AequalynSettings.setPanelLook("console", "radius", v)
        }
        CcSlider {
            title: "Opacity"
            from: 40; to: 100; step: 5; unit: "%"
            value: page.own.opacity
            onCommitted: v => AequalynSettings.setPanelLook("console", "opacity", v)
        }
        CcSlider {
            title: "Surface opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.surfaceOpacity
            onCommitted: v => AequalynSettings.setPanelLook("console", "surfaceOpacity", v)
        }
        CcSlider {
            title: "Lines and border opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.linesOpacity
            onCommitted: v => AequalynSettings.setPanelLook("console", "linesOpacity", v)
        }
        CcSlider {
            title: "Ornament opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.ornamentOpacity
            onCommitted: v => AequalynSettings.setPanelLook("console", "ornamentOpacity", v)
        }
        CcSlider {
            title: "Tint"
            sub: "How much of the accent is in the fill."
            from: 0; to: 40; step: 2; unit: "%"
            value: page.own.barTint
            onCommitted: v => AequalynSettings.setPanelLook("console", "barTint", v)
        }
        StyleEditor {
            Layout.fillWidth: true
            Layout.leftMargin: 12; Layout.rightMargin: 12; Layout.bottomMargin: 10
            theme: Cc.theme
            look: page.own
            pal: Colors.fromTheme(Cc.theme)
            onChanged: changes => { for (const k in changes) AequalynSettings.setPanelLook("console", k, changes[k]); }
        }
    }

    CcSection {
        visible: page.cfg.look === "own" && page.own.ornaments === "brackets"
        title: "Bracket"
        CcSlider {
            title: "Bracket"
            from: 3; to: 16; step: 1; unit: " px"
            value: page.own.bracket
            onCommitted: v => AequalynSettings.setPanelLook("console", "bracket", v)
        }
    }
    // what the bar and the docks have on top of a panel's look
    Repeater {
        model: page.cfg.look === "own" ? [
            { key: "paletteUse", title: "Palette", options: [{ key: "accent", label: "On the outlines" }, { key: "fill", label: "In the fill" }] },
            { key: "outlineGradientDir", title: "Line fade", options: [{ key: "along", label: "Along" }, { key: "diagonal", label: "Diagonal" }, { key: "across", label: "Across" }] },
            { key: "shadowDir", title: "Shadow", options: [{ key: "around", label: "All around" }, { key: "windows", label: "Upwards" }] },
            { key: "accentCap", title: "End cap", options: [{ key: "none", label: "None" }, { key: "start", label: "Start" }, { key: "end", label: "End" }, { key: "both", label: "Both" }] }
        ] : []
        delegate: CcSection {
            id: extra
            required property var modelData
            title: extra.modelData.title
            CcChoice {
                options: extra.modelData.options
                current: page.own[extra.modelData.key]
                onChosen: k => AequalynSettings.setPanelLook("console", extra.modelData.key, k)
            }
        }
    }

    CcSection {
        title: "Colors"
        hint: "A bar or a dock in the theme's colors gives the theme's."
        CcChoice {
            options: [{ key: "theme", label: "The theme's" }, { key: "bar", label: "The bar's" },
                      { key: "dock", label: "The first dock's" }, { key: "custom", label: "Your own" }]
            current: page.cfg.colors
            onChosen: k => page.set("colors", k)
        }
        Repeater {
            model: page.cfg.colors === "custom" ? [{ key: "customBg", label: "Background" }, { key: "customFg", label: "Text" },
                                                   { key: "accentColor", label: "Accent" }] : []
            delegate: RowLayout {
                id: colorRow
                required property var modelData
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                spacing: 10
                Rectangle {
                    implicitWidth: 24; implicitHeight: 24; radius: 6
                    color: page.cfg[colorRow.modelData.key]
                    border.width: 1
                    border.color: Cc.alpha(Cc.theme.textPrimary, 0.25)
                }
                Text {
                    Layout.preferredWidth: 180
                    text: Tr.t(colorRow.modelData.label)
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 11
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
                }
                CcField {
                    id: hex
                    Layout.fillWidth: true
                    placeholder: "#1a1b26"
                    text: page.cfg[colorRow.modelData.key]
                    onAccepted: {
                        if (/^#[0-9a-fA-F]{6}$/.test(text.trim())) page.set(colorRow.modelData.key, text.trim())
                        text = Qt.binding(() => page.cfg[colorRow.modelData.key])
                    }
                }
            }
        }
    }

    CcSection {
        title: "On its screen"
        CcSlider {
            title: "Wallpaper"
            sub: "How much of it shows behind the console."
            from: 0; to: 100; step: 5; unit: "%"
            value: page.cfg.wallpaper
            onCommitted: v => page.set("wallpaper", v)
        }
        CcSlider {
            title: "Text size"
            sub: "Larger reads better from the couch."
            from: 80; to: 130; step: 5; unit: "%"
            value: page.cfg.textSize
            onCommitted: v => page.set("textSize", v)
        }
        CcToggle { title: "Aequalyn's mark"; checked: page.cfg.logo; onToggled: v => page.set("logo", v) }
        CcToggle { title: "Battery"; checked: page.cfg.battery; onToggled: v => page.set("battery", v) }
        CcToggle { title: "What the buttons do"; sub: "The line at the foot of the screen."; checked: page.cfg.hints; onToggled: v => page.set("hints", v) }
    }
    CcSection {
        title: "Game covers"
        CcChoice {
            options: [{ key: "small", label: "Small" }, { key: "medium", label: "Medium" }, { key: "large", label: "Large" }]
            current: page.cfg.covers
            onChosen: k => page.set("covers", k)
        }
        CcChoice {
            options: [{ key: "framed", label: "Inside the card" }, { key: "full", label: "Over the whole card" }]
            current: page.cfg.cards
            onChosen: k => page.set("cards", k)
        }
    }

    CcRow {
        icon: "\u{F0450}"
        title: "Back to how it came"
        sub: "It follows the panels and the theme again."
        action: "Reset"
        onActivated: AequalynSettings.resetConsole()
    }
}

// Files: how Aequalyn FM looks, is laid out and moves, and your own entries in its menu
// (settings.json, "files", style/FilesLook.js; a look of its own in "panelLook" -> "files").
// Every open window changes as you change it here.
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
    title: "Files"
    sub: "How Aequalyn FM looks and behaves. An open window changes as you choose."
    tabs: ["Look", "Layout", "Items", "Effects", "Your actions"]

    readonly property var cfg: AequalynSettings.filesCfg
    readonly property var own: ConsoleLook.withExtras(AequalynSettings.panelStyle("files"), (AequalynSettings.panelLookCfg || {}).files)
    function set(key, value) { AequalynSettings.setFiles(key, value) }
    function setOwn(key, value) { AequalynSettings.setPanelLook("files", key, value) }

    // a choice of one setting, and an amount of one
    component Pick: CcChoice {
        property string key: ""
        current: page.cfg[key]
        onChosen: k => page.set(key, k)
    }
    component Amount: CcSlider {
        property string key: ""
        value: page.cfg[key]
        onCommitted: v => page.set(key, v)
    }
    component OnOff: CcToggle {
        property string key: ""
        checked: page.cfg[key]
        onToggled: v => page.set(key, v)
    }

    CcRow {
        icon: "\u{F024B}"
        title: "Aequalyn FM"
        sub: "Open a window to see each change."
        action: "Open"
        onActivated: Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "aequalyn-fm", "window", Quickshell.env("HOME")])
    }

    // ---- look ----------------------------------------------------------------------------
    CcSection {
        visible: page.tab === 0
        title: "Look"
        hint: "The shape, surface, lines, ornaments and shadow of its parts."
        Pick {
            key: "look"
            options: [{ key: "plain", label: "Plain" }, { key: "panels", label: "Like the panels" }, { key: "bar", label: "Like the bar" },
                      { key: "dock", label: "Like the first dock" }, { key: "cursor", label: "Like the cursor" }, { key: "own", label: "Its own" }]
        }
    }
    CcSection {
        visible: page.tab === 0 && page.cfg.look !== "plain"
        title: "Parts that wear it"
        OnOff { key: "onFolder"; title: "The folder" }
        OnOff { key: "onSidebar"; title: "The sidebar" }
        OnOff { key: "onPreview"; title: "The preview" }
        OnOff { key: "onToolbar"; title: "The bar at the top" }
        OnOff { key: "onMenus"; title: "Menus and dialogs" }
    }
    CcSection {
        visible: page.tab === 0 && page.cfg.look === "own"
        title: "A look of its own"
        hint: "It starts from the look all panels share; what you change here is for files alone."
        CcSlider {
            title: "Corners"
            from: 0; to: 32; step: 1; unit: " px"
            value: page.own.radius
            onCommitted: v => page.setOwn("radius", v)
        }
        CcSlider {
            title: "Opacity"
            from: 40; to: 100; step: 5; unit: "%"
            value: page.own.opacity
            onCommitted: v => page.setOwn("opacity", v)
        }
        CcSlider {
            title: "Surface opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.surfaceOpacity
            onCommitted: v => page.setOwn("surfaceOpacity", v)
        }
        CcSlider {
            title: "Lines and border opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.linesOpacity
            onCommitted: v => page.setOwn("linesOpacity", v)
        }
        CcSlider {
            title: "Ornament opacity"
            from: 0; to: 100; step: 5; unit: "%"
            value: page.own.ornamentOpacity
            onCommitted: v => page.setOwn("ornamentOpacity", v)
        }
        CcSlider {
            title: "Tint"
            sub: "How much of the accent is in the fill."
            from: 0; to: 40; step: 2; unit: "%"
            value: page.own.barTint
            onCommitted: v => page.setOwn("barTint", v)
        }
        StyleEditor {
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            theme: Cc.theme
            look: page.own
            pal: Colors.fromTheme(Cc.theme)
            onChanged: changes => { for (const k in changes) page.setOwn(k, changes[k]) }
        }
    }
    CcSection {
        visible: page.tab === 0
        title: "Colors"
        hint: "A bar or a dock in the theme's colors gives the theme's."
        Pick {
            key: "colors"
            options: [{ key: "theme", label: "The theme's" }, { key: "bar", label: "The bar's" },
                      { key: "dock", label: "The first dock's" }, { key: "custom", label: "Your own" }]
        }
        Repeater {
            model: page.cfg.colors === "custom" ? [{ key: "customBg", label: "Background" }, { key: "customFg", label: "Text" },
                                                   { key: "accentColor", label: "Accent" }] : []
            delegate: RowLayout {
                id: colorRow
                required property var modelData
                Layout.fillWidth: true
                readonly property bool ccPart: true
                spacing: 14
                Rectangle {
                    implicitWidth: 32; implicitHeight: 32; radius: 8
                    color: page.cfg[colorRow.modelData.key]
                    border.width: 1
                    border.color: Cc.alpha(Cc.theme.textPrimary, 0.25)
                }
                Text {
                    Layout.preferredWidth: 180
                    text: Tr.t(colorRow.modelData.label)
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: Cc.nameSize
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
                }
                CcField {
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
        Amount {
            key: "opacity"
            title: "Window opacity"
            sub: "Lower lets the wallpaper show behind it."
            from: 30; to: 100; step: 5; unit: "%"
        }
    }

    // ---- layout --------------------------------------------------------------------------
    CcSection {
        visible: page.tab === 1
        title: "Density"
        hint: "How much room rows, places and pictures have."
        Pick {
            key: "density"
            options: [{ key: "compact", label: "Compact" }, { key: "normal", label: "Normal" }, { key: "airy", label: "Airy" }]
        }
        Amount { key: "textSize"; title: "Text size"; from: 80; to: 130; step: 5; unit: "%" }
        Amount { key: "gap"; title: "Space between its parts"; from: 4; to: 28; step: 1; unit: " px" }
    }
    CcSection {
        visible: page.tab === 1
        title: "Widths"
        Amount { key: "sidebarWidth"; title: "Sidebar"; from: 160; to: 320; step: 10; unit: " px" }
        Amount { key: "previewWidth"; title: "Preview"; from: 240; to: 480; step: 10; unit: " px" }
        Amount { key: "columnWidth"; title: "Each column"; sub: "In the columns view, Ctrl + 3."; from: 140; to: 360; step: 10; unit: " px" }
    }
    CcSection {
        visible: page.tab === 1
        title: "Tabs"
        Pick {
            key: "tabs"
            options: [{ key: "always", label: "Always shown" }, { key: "many", label: "With two or more" }]
        }
    }
    CcSection {
        visible: page.tab === 1
        title: "Shown"
        OnOff { key: "footer"; title: "The line at the foot"; sub: "How many items there are, and the space left." }
        OnOff { key: "details"; title: "Every detail in the preview"; sub: "What fills a folder, a photo's camera, a song's album, and more." }
        OnOff { key: "focus"; title: "The folder alone"; sub: "No bar, tabs or foot; F11 in the window turns it on and off." }
    }

    // ---- items ---------------------------------------------------------------------------
    CcSection {
        visible: page.tab === 2
        title: "Folders"
        Pick {
            key: "folders"
            options: [{ key: "theme", label: "Drawn in the theme" }, { key: "system", label: "From the icon theme" }]
        }
        Pick {
            visible: page.cfg.folders === "theme"
            key: "folderColor"
            options: [{ key: "accent", label: "Accent" }, { key: "text", label: "Like the text" }, { key: "palette", label: "Each its own color" }]
        }
    }
    CcSection {
        visible: page.tab === 2
        title: "Pictures"
        Amount { key: "thumbRound"; title: "Rounded pictures"; sub: "At 50% a square one is a circle."; from: 0; to: 50; step: 2; unit: "%" }
        OnOff { key: "thumbFill"; title: "Square pictures"; sub: "Each fills the same square, cut to fit." }
    }
    CcSection {
        visible: page.tab === 2
        title: "Names and cards"
        Amount { key: "nameLines"; title: "Lines of a name"; sub: "Under a picture in the grid."; from: 1; to: 3; step: 1 }
        OnOff { key: "tiles"; title: "A card behind each item" }
    }
    CcSection {
        visible: page.tab === 2
        title: "Lists"
        OnOff { key: "colSize"; title: "Size" }
        OnOff { key: "colDate"; title: "Modified" }
        OnOff { key: "colType"; title: "File type" }
        OnOff { key: "stripes"; title: "Striped rows" }
    }

    // ---- effects -------------------------------------------------------------------------
    CcSection {
        visible: page.tab === 3
        title: "What is picked"
        Pick {
            key: "select"
            options: [{ key: "fill", label: "Filled" }, { key: "outline", label: "Outlined" }, { key: "glow", label: "Glow" },
                      { key: "edge", label: "Edge" }, { key: "underline", label: "Underlined" }]
        }
    }
    CcSection {
        visible: page.tab === 3
        title: "Under the pointer"
        Pick {
            key: "hover"
            options: [{ key: "tint", label: "Tint" }, { key: "lift", label: "Lift" }, { key: "zoom", label: "Zoom" },
                      { key: "tilt", label: "Tilt" }, { key: "glow", label: "Glow" }, { key: "none", label: "None" }]
        }
    }
    CcSection {
        visible: page.tab === 3
        title: "Opening a folder"
        Pick {
            key: "enter"
            options: [{ key: "slide", label: "Slide" }, { key: "fade", label: "Fade" }, { key: "zoom", label: "Zoom" },
                      { key: "rise", label: "Rise" }, { key: "none", label: "None" }]
        }
    }
    CcSection {
        visible: page.tab === 3
        title: "Items arriving"
        Pick {
            key: "arrive"
            options: [{ key: "pop", label: "Pop" }, { key: "fade", label: "Fade" }, { key: "rise", label: "Rise" },
                      { key: "fall", label: "Fall" }, { key: "flip", label: "Flip" }, { key: "none", label: "None" }]
        }
        Amount { key: "speed"; title: "Length of the animations"; sub: "At 0 nothing moves."; from: 0; to: 200; step: 10; unit: "%" }
    }
    CcSection {
        visible: page.tab === 3
        title: "Around the pointer"
        Amount { key: "light"; title: "Light around the pointer"; from: 0; to: 100; step: 5; unit: "%"; zeroText: Tr.t("Off") }
        Amount { visible: page.cfg.light > 0; key: "lightSize"; title: "How far it reaches"; from: 80; to: 480; step: 20; unit: " px" }
    }
    CcSection {
        visible: page.tab === 3
        title: "A click"
        Pick {
            key: "click"
            options: [{ key: "none", label: "None" }, { key: "ring", label: "Ring" }, { key: "pulse", label: "Pulse" }, { key: "sparks", label: "Sparks" }]
        }
    }

    // ---- your actions --------------------------------------------------------------------
    CcSection {
        visible: page.tab === 4
        title: "Your actions"
        hint: "Commands of your own in the right-click menu. The files picked are \"$@\" in the command, and it starts in the open folder."
        Repeater {
            model: page.cfg.actions
            delegate: CcRow {
                id: actionRow
                required property var modelData
                required property int index
                icon: "\u{F018D}"
                translated: false
                title: actionRow.modelData.label
                sub: actionRow.modelData.command
                action2: Tr.t("Remove")
                onActivated2: page.set("actions", page.cfg.actions.filter((a, i) => i !== actionRow.index))
            }
        }
        CcNote {
            visible: page.cfg.actions.length === 0
            text: "None yet. For example: Make smaller, with mogrify -resize 50% \"$@\""
        }
    }
    CcSection {
        id: adding
        visible: page.tab === 4
        title: "Add one"
        property string on: "any"
        function add() {
            if (label.text.trim() === "" || command.text.trim() === "") return
            page.set("actions", page.cfg.actions.concat([{ label: label.text, command: command.text, on: adding.on }]))
            label.text = ""
            command.text = ""
        }
        CcField { id: label; Layout.fillWidth: true; placeholder: "Its name in the menu"; onAccepted: command.forceInput() }
        CcField { id: command; Layout.fillWidth: true; placeholder: "The command to run"; onAccepted: adding.add() }
        CcChoice {
            options: [{ key: "any", label: "Files and folders" }, { key: "files", label: "Only files" }, { key: "folders", label: "Only folders" }]
            current: adding.on
            onChosen: k => adding.on = k
        }
        CcButton {
            text: "Add"
            primary: true
            enabled: label.text.trim() !== "" && command.text.trim() !== ""
            onClicked: adding.add()
        }
    }

    CcRow {
        visible: page.tab !== 4
        icon: "\u{F0450}"
        title: "Back to how it came"
        sub: "The plain window again. Your actions stay."
        action: "Reset"
        onActivated: AequalynSettings.resetFiles()
    }
}

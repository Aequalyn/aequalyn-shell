// Theme: where the desktop's colours come from, a theme (its colours, and its own
// wallpapers when "A theme brings its wallpapers" is on) or the wallpaper (colours made
// from whatever wallpaper is on), the themes themselves, and how wallpaper colours are
// made (Atelier's palette pane).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "../../../plugins/atelier"
import "root:/plugins/kit"
import "../../../style/BarLooks.js" as BarLooks
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Theme"
    sub: "Colours and wallpapers that belong together, or colours made from your wallpaper. Super + T picks one from anywhere."
    tabs: ["Themes", "How colours are made"]

    readonly property var svc: AtelierHost.docks
    // the themes with their own colours and wallpapers, as the picker lists them
    readonly property var themes: (Cc.theme && Cc.theme.folderThemes ? Cc.theme.folderThemes : [])
        .filter(f => f.hasPalette && (f.backgrounds || []).length > 0)
    property var followers: []
    Process {
        running: true
        command: ["aequalyn-app-themes", "--list"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.followers = JSON.parse(text).filter(x => x && x.id && x.name); } catch (e) {} }
        }
    }
    readonly property var current: Cc.theme && Cc.theme.currentFolderId ? Cc.theme.folderTheme(Cc.theme.currentFolderId) : null

    // your desktop in these colours: the bar, docks and windows as they are
    stageHeight: 320
    stage: Stage {
        anchors.fill: parent
        theme: Cc.theme
        font: Cc.mono
        wallpaper: Cc.wallpaper
        barLook: BarLooks.clean(AequalynSettings.barStyleWorn)
        barSize: Math.round(AequalynSettings.barHeight * 0.75)
        docks: page.svc && AequalynSettings.dockEnabled ? page.svc.docks.map((d, i) => {
            const e = page.svc.effective(i);
            return { look: e, pal: page.svc.palette(e), edge: d.edge, icons: Math.max(3, Math.min(6, d.apps.length)) };
        }) : []
    }

    actions: [
        CcButton {
            text: "Browse themes"; icon: "\u{F03D8}"; primary: true
            onClicked: Cc.ipc(["atelier", "open", "themes"], true)
        }
    ]

    // ---- where the colours come from ------------------------------------------------------
    CcSection {
        visible: page.tab === 0
        title: "Colours come from"
        hint: Cc.theme.wallpaperMode ? "Every new wallpaper repaints the desktop, apps and terminals."
                                     : "The theme's own colours, whatever the wallpaper."
        CcChoice {
            options: [{ key: "theme", label: "The theme" }, { key: "wallpaper", label: "The wallpaper" }]
            current: Cc.theme.wallpaperMode ? "wallpaper" : "theme"
            onChosen: key => {
                if (key === "wallpaper") { Cc.theme.setWallpaperMode(); AequalynSettings.retheme(); }
                else Cc.theme.useThemeColours(Cc.theme.currentFolderId);
            }
        }
    }
    CcToggle {
        visible: page.tab === 0
        title: "A theme brings its wallpapers"
        sub: "On: picking a theme also puts on its first wallpaper. Off: only its colours; your wallpaper stays."
        checked: AequalynSettings.atelierCfg.themeWallpapers !== false
        onToggled: v => AequalynSettings.setIn("atelier", "themeWallpapers", v)
    }

    // ---- one look everywhere ------------------------------------------------------------
    readonly property var match: AequalynSettings.matchCfg
    CcSection {
        visible: page.tab === 0
        title: "One look everywhere"
        hint: page.match.on ? "The bar, docks, Showcase and cursor match. Turning it off brings back the look each had. Super + Ctrl + M."
                            : "The bar, docks, Showcase, cursor and text can all have the same look. Super + Ctrl + M."
        CcToggle {
            title: "Everything matches"
            sub: "Shape, surface, lines, ornaments and shadow, the same on all of them."
            checked: page.match.on
            onToggled: v => AequalynSettings.setMatch({ on: v })
        }
        Repeater {
            model: [{ key: "bar", title: "The bar joins" }, { key: "dock", title: "The docks join" }, { key: "showcase", title: "Showcase joins" },
                    { key: "cursor", title: "The cursor joins", sub: "The one made in Plume." },
                    { key: "panels", title: "The panels join", sub: "Every panel wears the leading look; a kind of panel set on its own in Panels keeps what you set for it." },
                    { key: "text", title: "The text joins", sub: "One font: Showcase is in the UI font, or the UI font is Showcase's while Showcase leads." },
                    { key: "colors", title: "Their colours too", sub: "Off: only the look; each keeps its own colours." }]
            delegate: CcToggle {
                required property var modelData
                visible: page.match.on
                title: modelData.title
                sub: modelData.sub || ""
                checked: page.match[modelData.key] === true
                onToggled: v => AequalynSettings.setMatch({ [modelData.key]: v })
            }
        }
    }
    CcSection {
        visible: page.tab === 0 && page.match.on
        title: "They take the look of"
        hint: page.match.lead === "last" ? "Pick a look for any of them and the others take it." : "The others always take their look from it."
        CcChoice {
            options: [{ key: "last", label: "Whichever I change last" }, { key: "bar", label: "The bar" }, { key: "dock", label: "The dock" },
                      { key: "showcase", label: "Showcase" }, { key: "cursor", label: "The cursor" }]
            current: page.match.lead
            onChosen: key => AequalynSettings.setMatch({ lead: key })
        }
    }
    CcSection {
        visible: page.tab === 0
        title: "Each theme's look"
        hint: page.match.perTheme === "off" ? "A theme brings its colours and wallpapers; the look stays."
            : "A theme brings back the bar, docks, Showcase, cursor and fonts you last wore with it"
              + (page.match.perTheme === "auto" ? ", and a ready-made look the first time." : ".")
        CcChoice {
            options: [{ key: "off", label: "The same with every theme" }, { key: "remember", label: "Its own" }, { key: "auto", label: "Its own, picked for new ones" }]
            current: page.match.perTheme
            onChosen: key => AequalynSettings.setMatch({ perTheme: key })
        }
        CcButton {
            visible: page.match.perTheme !== "off" && KitMatch.count > 0
            text: "Forget the looks"; icon: "\u{F0450}"
            onClicked: KitMatch.forget()
        }
    }

    // ---- the themes -----------------------------------------------------------------------
    CcSection {
        visible: page.tab === 0
        title: "Your themes"
        hint: Cc.theme.wallpaperMode ? "Picking one goes back to a theme's colours."
            : page.current ? Tr.t(page.current.backgrounds.length === 1 ? "%1 is on, with %2 wallpaper." : "%1 is on, with %2 wallpapers.", [page.current.name, page.current.backgrounds.length]) : ""
        GridLayout {
            Layout.fillWidth: true
            columns: Math.max(2, Math.floor(width / 260))
            columnSpacing: 10
            rowSpacing: 10
            Repeater {
                model: page.themes
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    readonly property bool on: !Cc.theme.wallpaperMode && page.current && page.current.id === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: shot.height + 54
                    radius: 14
                    color: on ? Cc.alpha(Cc.theme.accentPrimary, 0.14) : (tileArea.containsMouse ? Cc.theme.bgHover : Cc.theme.bgSurface)
                    border.width: 2
                    border.color: on ? Cc.theme.accentPrimary : "transparent"
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: on

                    Image {
                        id: shot
                        x: 8; y: 8
                        width: parent.width - 16
                        height: Math.round(width * 9 / 16)
                        readonly property string still: AtelierService.still(tile.modelData.preview || tile.modelData.backgrounds[0])
                        source: still ? "file://" + still : ""
                        sourceSize: Qt.size(640, 360)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        clip: true
                    }
                    // its colours, on the picture
                    Row {
                        anchors.left: shot.left
                        anchors.bottom: shot.bottom
                        anchors.margins: 6
                        spacing: 3
                        Repeater {
                            model: ["bgBase", "accentPrimary", "accentCyan", "accentGreen", "accentOrange", "accentRed"]
                            delegate: Rectangle {
                                required property string modelData
                                width: 12; height: 12; radius: 3
                                color: tile.modelData[modelData] || "transparent"
                                border.width: 1
                                border.color: Qt.rgba(0, 0, 0, 0.35)
                            }
                        }
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: count.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                        text: Tr.maybe(tile.modelData.name)
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                        color: Cc.theme.textPrimary
                        font.family: Cc.sans
                        font.pixelSize: 13
                        font.weight: tile.on ? Font.DemiBold : Font.Normal
                    }
                    Text {
                        id: count
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 13
                        text: Tr.maybe(tile.modelData.backgrounds.length + " \u{F0E09}")
                        color: Cc.theme.textMuted
                        font.family: Cc.mono
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: tileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Cc.theme.setFolderTheme(tile.modelData.id)
                    }
                }
            }
        }
        CcNote {
            visible: page.themes.length === 0
            text: "No themes found. A theme is a folder with a theme.json and a backgrounds folder."
        }
    }

    CcSection {
        visible: page.tab === 0
        CcToggle {
            setting: "themeApps"
            title: "Apps use these colours too"
            sub: "Files, terminals, editors, notes, Discord and more match your desktop. Off leaves them as they come."
        }
        // the installed apps that can follow (aequalyn-app-themes --list), each with its switch
        CcMore {
            visible: AequalynSettings.themeApps && page.followers.length > 0
            title: "Which apps"
            Repeater {
                model: page.followers
                delegate: CcToggle {
                    required property var modelData
                    title: modelData.name
                    sub: modelData.id === "telegram" ? "Once, in Telegram: Chat Settings, Choose from file, and pick ~/.local/share/aequalyn/telegram/Aequalyn.tdesktop-theme. After that it follows each time it opens."
                        : modelData.live ? "Changes while it is open." : "Changes the next time it opens."
                    checked: AequalynSettings.themeAppsOff.indexOf(modelData.id) < 0
                    onToggled: v => {
                        const off = AequalynSettings.themeAppsOff.filter(x => x !== modelData.id);
                        AequalynSettings.apply("themeAppsOff", v ? off : off.concat([modelData.id]));
                    }
                }
            }
        }
        CcToggle {
            setting: "themeReopen"
            title: "Open apps again so they change too"
            sub: "Firefox, mail, viewers and others read their colours only as they start. They close and come back where they were, only when nothing open would be lost."
        }
        CcToggle {
            title: "Show each theme on the whole desktop while choosing"
            sub: "In the picker, the bar, dock and windows take the colours of the theme you are on until you pick one or close it."
            checked: AequalynSettings.atelierCfg.livePreview !== false
            onToggled: v => AequalynSettings.setIn("atelier", "livePreview", v)
        }
        CcToggle {
            setting: "themeBrowser"
            title: "Browsers use these colours too"
            sub: "Firefox and its relatives take the whole theme. Chromium, Chrome, Brave and Edge take the bar's base colour from a managed policy, and each change of it asks for admin permission. Off removes both."
        }
    }
    CcMore {
        visible: page.tab === 0
        title: "Add your own theme"
        CcNote {
            text: "A theme is a folder in ~/.config/aequalyn/themes: a theme.json with its name and colours, and a backgrounds folder with one or more wallpapers. It shows here and in Super + T as soon as it is there."
        }
        CcButton {
            text: "Open the themes folder"; icon: "\u{F024B}"
            onClicked: Cc.run(["sh", "-c", "mkdir -p \"$HOME/.config/aequalyn/themes\" && xdg-open \"$HOME/.config/aequalyn/themes\""])
        }
    }

    // ---- how wallpaper colours are made --------------------------------------------------
    Loader {
        visible: page.tab === 1
        active: page.opened(1)
        Layout.fillWidth: true
        Layout.preferredHeight: item ? item.contentHeight : 0
        sourceComponent: Component {
            PalettePane {
                interactive: false
                theme: Cc.theme
                font: Cc.mono
            }
        }
    }
}

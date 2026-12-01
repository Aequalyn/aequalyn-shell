// Screensaver: after a while without input, a scene with the ae mark or the aequalyn name fills
// the screens (plugins/screensaver). Here: whether it comes, after how long, which scene or a
// random one, in which colours, and a preview. The settings are the plugin's own (KitStore).
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "root:/plugins/kit"
import "../../../plugins/screensaver/Scenes.js" as Scenes
import ".."

CcPage {
    id: page
    title: "Screensaver"
    sub: "A moving scene with the ae mark or the aequalyn name when the computer has been left alone. Any key or move of the mouse brings the desktop back."

    KitStore {
        id: store
        pluginId: "screensaver"
        defaults: ({ enabled: true, minutes: 5, scene: "random", change: 3, colors: "scene", clock: false })
    }
    readonly property string scene: String(store.get("scene"))
    readonly property string shown: Scenes.byId(scene) ? scene : "breathe"
    readonly property var info: Scenes.byId(shown)

    CcSection {
        title: "When"
        hint: "It waits while something keeps the screen awake, a video for instance."
        CcToggle {
            title: "Show the screensaver"
            checked: store.get("enabled") !== false
            onToggled: v => store.set("enabled", v)
        }
        CcSlider {
            title: "After"
            from: 1; to: 60; step: 1; unit: " min"
            value: Number(store.get("minutes")) || 5
            onMoved: v => store.set("minutes", Math.round(v))
        }
    }

    CcSection {
        title: "Scene"
        hint: page.scene === "random" ? "A different scene every few minutes, never the same one twice running."
            : page.info.about + "."
        // a live preview of the chosen scene (of one scene, when random is chosen)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: width * 9 / 16
            Layout.maximumHeight: 300
            radius: 8
            color: "black"
            clip: true
            Loader {
                id: preview
                anchors.fill: parent
                source: Qt.resolvedUrl("../../../plugins/screensaver/scenes/" + Scenes.file(page.shown) + ".qml")
                property real t: 0
                NumberAnimation on t { from: 0; to: 1; loops: Animation.Infinite; duration: page.info.period; running: page.visible }
                onLoaded: {
                    item.t = Qt.binding(() => preview.t)
                    item.mode = Qt.binding(() => String(store.get("colors")) === "scene" ? page.info.mode : String(store.get("colors")))
                    item.pal = Qt.binding(() => ({ bg: Qt.darker(Cc.theme.bgBase, 2.2), a: Cc.theme.accentPrimary,
                                                   b: Cc.theme.accentCyan, c: Cc.theme.accentGreen, ink: Cc.theme.textPrimary }))
                }
            }
        }
        CcSegments {
            options: [{ key: "random", label: "Random" }].concat(Scenes.list.map(s => ({ key: s.id, label: s.name })))
            current: page.scene
            onChosen: key => store.set("scene", key)
        }
        CcSlider {
            visible: page.scene === "random"
            title: "A new scene every"
            from: 1; to: 15; step: 1; unit: " min"
            value: Number(store.get("change")) || 3
            onMoved: v => store.set("change", Math.round(v))
        }
    }

    CcSection {
        title: "Colours"
        hint: "As each scene is made (in the theme's colours, in turning colours, or in greys), or all of them one way."
        CcSegments {
            options: [{ key: "scene", label: "As made" }, { key: "theme", label: "Theme" },
                      { key: "color", label: "Turning colours" }, { key: "mono", label: "Greys" }]
            current: String(store.get("colors"))
            onChosen: key => store.set("colors", key)
        }
        CcToggle {
            title: "Show the time"
            sub: "A small clock in a corner of every scene."
            checked: store.get("clock") === true
            onToggled: v => store.set("clock", v)
        }
    }

    CcSection {
        title: "Try it"
        CcButton {
            text: "Preview"
            icon: "\u{F0350}"
            onClicked: Quickshell.execDetached(["qs", "ipc", "call", "screensaver", "start", page.scene === "random" ? "" : page.scene])
        }
    }
}

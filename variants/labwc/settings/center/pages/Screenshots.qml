// Screenshots: what happens once one is taken, and how a part of the screen is chosen
// (plugins/screenshot; the settings are the plugin's own, KitStore).
import QtQuick
import Quickshell
import "root:/plugins/kit"
import ".."

CcPage {
    id: page
    title: "Screenshots"
    plugin: "screenshot"
    sub: "Print takes a part of the screen, Shift + Print all of it. Each picture is saved in Pictures, in Screenshots."

    KitStore {
        id: store
        pluginId: "screenshot"
        defaults: ({ after: "edit", freeze: true, tool: "arrow", color: "#ff3b30", size: 1 })
    }
    function run(args) { Quickshell.execDetached(["sh", "-c", 'sleep 0.6; exec aequalyn-screenshot "$@"', "sh"].concat(args)) }

    CcSection {
        title: "After taking one"
        hint: "The editor has arrows, text, blur, crop and more. The picture as it was taken always stays."
        CcChoice {
            options: [{ key: "edit", label: "Open the editor" }, { key: "message", label: "A message with Edit" }, { key: "quiet", label: "Only a message" }]
            current: String(store.get("after"))
            onChosen: k => store.set("after", k)
        }
    }
    CcSection {
        title: "Choosing a part"
        CcToggle {
            title: "Keep the screen still"
            sub: "Videos and menus stop while you choose, so you get what you saw."
            checked: store.get("freeze") !== false
            onToggled: v => store.set("freeze", v)
        }
    }
    CcRow {
        icon: "\u{F03EB}"
        title: "The last screenshot"
        sub: "Open it in the editor again."
        action: "Edit"
        onActivated: page.run(["edit"])
    }
}

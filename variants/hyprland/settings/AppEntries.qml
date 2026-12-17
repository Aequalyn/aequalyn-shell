pragma Singleton
// The installed apps, for everything that lists or looks them up (the launcher, the
// programs menu, the docks).
//
// Quickshell tells of every desktop entry on its own: reading 600 of them, at start or
// after an install, is 600 changes of its list. Anything bound to that list directly is
// worked out 600 times, each time over all the entries, which froze the shell for many
// seconds. So only this file listens to it, waits until it is quiet and then updates once:
// bind to `apps` or `rev`, never to DesktopEntries.applications.
import QtQuick
import Quickshell
import Quickshell.Io
import "AppList.js" as AppList

Singleton {
    id: root

    // plain rows (AppList.row), one per name, sorted
    property var apps: []
    // goes up when the apps changed. Read it in a binding that calls byId or lookup
    property int rev: 0

    // the entry of an app id: Quickshell's own, else what only the scan below saw
    function byId(id) { return DesktopEntries.byId(id) || root.scannedById["i" + id] || null }

    // the entry a window belongs to, by its app id (a snap's windows don't carry its entry's name)
    function lookup(appId) {
        if (!appId) return null
        const e = DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId)
        if (e) return e
        const id = root.byAlias["a" + String(appId).toLowerCase()]
        return id ? root.byId(id) : null
    }

    // where an icon name was found last, so a name the icon theme lacks is searched for once
    // and not by every row that shows it ("" = nowhere). Forgotten when the apps change
    property var icons: ({})

    property var byAlias: ({})
    property var scanned: []
    property var scannedById: ({})
    property string scanText: ""

    function update() {
        const rows = []
        const list = DesktopEntries.applications.values
        for (let i = 0; i < list.length; i++) if (list[i]) rows.push(AppList.row(list[i]))
        const alias = {}
        for (const r of rows.concat(root.scanned)) {
            const own = r.startupClass ? [r.startupClass.toLowerCase()] : []
            for (const a of AppList.aliases(r.id).concat(own)) if (!alias["a" + a]) alias["a" + a] = r.id
        }
        root.byAlias = alias
        root.icons = ({})
        root.apps = AppList.merge([rows, root.scanned])
        root.rev++
    }

    Timer { id: settle; interval: 60; onTriggered: root.update() }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { settle.restart() }
    }
    Component.onCompleted: { settle.restart(); root.scan() }

    // A directory that appeared after the shell started (the first snap or Flatpak) is not
    // one Quickshell watches, so the launchers have the directories read again as they open.
    function scan() { if (!scanProc.running) scanProc.running = true }
    Process {
        id: scanProc
        command: ["bash", "-c", `
shopt -s nullglob
d=\${XDG_DATA_HOME:-$HOME/.local/share}:\${XDG_DATA_DIRS:-/usr/local/share:/usr/share}
d=$d:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share:/var/lib/snapd/desktop
IFS=:; declare -A seen; f=()
for x in $d; do
  x=\${x%/}; [ -n "$x" ] && [ -z "\${seen[$x]}" ] || continue
  seen[$x]=1; f+=("$x"/applications/*.desktop)
done
[ \${#f[@]} -gt 0 ] && exec awk '
  FNR == 1 { id = FILENAME; sub(/.*\\//, "", id); sub(/\\.desktop$/, "", id); skip = (id in done); done[id] = 1; on = 0 }
  skip { nextfile }
  /^\\[/ { on = ($0 ~ /^\\[Desktop Entry\\]/); next }
  on && /^(Name|GenericName|Comment|Exec|Path|Icon|Terminal|NoDisplay|Hidden|Type|Categories|Keywords|StartupWMClass)=/ {
    i = index($0, "="); print id "\\t" substr($0, 1, i - 1) "\\t" substr($0, i + 1)
  }' "\${f[@]}"
true`]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === root.scanText) return
                root.scanText = text
                const rows = AppList.parseScan(text), by = {}
                for (const r of rows) by["i" + r.id] = r
                root.scanned = rows
                root.scannedById = by
                settle.restart()
            }
        }
    }
}

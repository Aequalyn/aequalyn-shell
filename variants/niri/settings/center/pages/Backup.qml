// Backup: your setup in one file, to keep or to bring to another computer -- and the
// system snapshots Limine can start, to go back in time.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Backup"
    sub: "Keep your setup, or move it to another computer. Snapshots go back in time."
    readonly property var b: Cc.backup

    // the snapshot rows ask twice before anything is replaced or deleted
    property var pendingDelete: []
    property bool pendingRestore: false

    function createSnapshot() {
        if (!page.b || page.b.snapshotsBusy) return
        page.b.createSnapshot(desc.text)
        desc.text = ""
    }

    function summaryLine() {
        if (!page.b) return ""
        if (!page.b.snapshotsLoaded) return "Read the snapshots and their boot entries."
        let s = ""
        if (page.b.numberLimit > 0) s += Tr.t("Keeps %1 by number", [page.b.numberLimit])
        if (page.b.bootUsage) s += (s ? "  ·  " : "") + Tr.t("%1% of the boot partition", [page.b.bootUsage.usedPercent.toFixed(0)])
        if (page.b.bootEntries.length) s += (s ? "  ·  " : "") + Tr.t("%1 in the Limine menu", [page.b.bootEntries.length])
        return s
    }

    CcSection {
        CcRow {
            icon: "\u{F0193}"
            title: "Save my setup"
            sub: "Settings, theme, bar, docks, layouts, pinned apps and the list of installed apps, in one file in your home folder."
            action: page.b && page.b.busy ? "Working…" : "Save"
            primary: true
            busy: page.b && page.b.busy
            onActivated: page.b.save()
        }
        CcRow {
            icon: "\u{F0552}"
            title: "Bring a setup back"
            sub: "From a file you saved before."
            action: "Choose a file"
            busy: page.b && page.b.busy
            onActivated: page.b.restore()
        }
    }
    CcNote {
        visible: page.b && page.b.status !== ""
        text: page.b ? page.b.status : ""
        color: Cc.theme.accentGreen
    }
    CcNote {
        visible: page.b && page.b.lastFile !== ""
        text: Tr.t("Last saved: %1", [page.b ? page.b.lastFile : ""])
    }

    // ---- the snapshot this session came from -------------------------------
    CcSection {
        visible: page.b && page.b.inSnapshot
        title: "Running from a snapshot"
        hint: "This session boots a copy of the system. Restore it to keep what you do here, then reboot."
        CcRow {
            icon: "\u{F0450}"
            highlight: true
            title: page.pendingRestore ? Tr.t("Restore snapshot #%1?", [page.b.bootedSnapshot])
                                       : Tr.t("Snapshot #%1 is running now", [page.b.bootedSnapshot])
            sub: page.pendingRestore
                 ? "Your system is replaced with this snapshot's files; a backup entry is kept so you can undo it. Reboot afterwards."
                 : "Changes made in this session are temporary and are lost at reboot unless you restore."
            action: page.b.snapshotsBusy ? "Working…" : (page.pendingRestore ? "Restore now" : "Restore…")
            primary: page.pendingRestore
            busy: page.b.snapshotsBusy
            action2: page.pendingRestore ? "Cancel" : ""
            onActivated: {
                if (page.pendingRestore) {
                    page.b.restoreBooted()
                    page.pendingRestore = false
                } else page.pendingRestore = true
            }
            onActivated2: page.pendingRestore = false
        }
    }

    // ---- system snapshots --------------------------------------------------
    CcSection {
        title: "System snapshots"
        hint: "Restore points of the whole system, kept after each change. The ones in the Limine menu can be started from the boot menu."
        CcRow {
            icon: "\u{F0450}"
            title: page.b && page.b.snapshotsLoaded ? Tr.t("%1 snapshots", [page.b.snapshots.length]) : "System snapshots"
            sub: page.summaryLine()
            action: page.b && page.b.snapshotsBusy ? "Working…" : (page.b && page.b.snapshotsLoaded ? "Refresh" : "Show")
            busy: page.b && page.b.snapshotsBusy
            onActivated: page.b.refreshSnapshots()
        }
        CcRow {
            icon: "\u{F0193}"
            title: "Take a snapshot"
            sub: "A restore point you can start from Limine, or restore from here."
            CcField {
                id: desc
                inputWidth: 170
                placeholder: "What changed? (optional)"
                onAccepted: page.createSnapshot()
            }
            CcButton {
                text: "Take"
                primary: true
                enabled: page.b && !page.b.snapshotsBusy
                onClicked: page.createSnapshot()
            }
        }
        Repeater {
            model: page.b ? page.b.snapshots : []
            delegate: CcRow {
                required property var modelData
                readonly property int sid: modelData.id
                readonly property bool picked: page.b && page.b.selectedSnapshots[sid] === true
                icon: "\u{F0450}"
                highlight: modelData.bootEntry === true
                title: "#" + sid + "  ·  " + (modelData.date || "").slice(0, 16)
                sub: (modelData.description && modelData.description.length ? modelData.description : "No description")
                     + (modelData.type === "pre" || modelData.type === "post" ? "  ·  " + modelData.type : "")
                     + (modelData.type === "post" && modelData.pre !== null ? " of #" + modelData.pre : "")
                     + (page.b && page.b.bootedSnapshot === sid ? "  ·  running now"
                        : modelData.bootEntry === true ? "  ·  in the boot menu" : "")
                clickable: !(page.b && page.b.bootedSnapshot === sid)
                onClicked: {
                    page.pendingDelete = []
                    page.b.toggleSnapshot(sid, !picked)
                }

                // the tick; the whole row is the target, so it needs no mouse area of its own
                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    width: 16; height: 16; radius: 4
                    color: picked ? Cc.theme.accentPrimary : "transparent"
                    border.width: 1
                    border.color: picked ? Cc.theme.accentPrimary : Cc.alpha(Cc.theme.textPrimary, 0.25)
                    Text {
                        anchors.centerIn: parent
                        visible: picked
                        text: Tr.maybe("✓")
                        color: Cc.theme.bgBase
                        font.family: Cc.sans
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }
            }
        }
        CcRow {
            visible: page.b && page.b.selectedCount > 0
            icon: "\u{F0450}"
            highlight: page.pendingDelete.length > 0
            title: page.pendingDelete.length
                   ? Tr.t(page.pendingDelete.length === 1 ? "Delete 1 snapshot?" : "Delete %1 snapshots?", [page.pendingDelete.length])
                   : Tr.t("%1 selected", [page.b.selectedCount])
            sub: page.pendingDelete.length
                 ? "This cannot be undone. Their Limine boot entries go too."
                 : "Click a snapshot above to pick it; a pre and its post go together."
            action: page.pendingDelete.length ? (page.b.snapshotsBusy ? "Working…" : "Delete now") : "Delete…"
            primary: page.pendingDelete.length > 0
            busy: page.b && page.b.snapshotsBusy
            action2: page.pendingDelete.length ? "Cancel" : "Clear"
            onActivated: {
                if (page.pendingDelete.length) {
                    page.b.deleteSelected()
                    page.pendingDelete = []
                } else page.pendingDelete = page.b.selectedIds.slice()
            }
            onActivated2: {
                if (page.pendingDelete.length) page.pendingDelete = []
                else page.b.clearSelection()
            }
        }
    }
    CcNote {
        visible: page.b && page.b.snapshotsStatus !== ""
        text: page.b ? page.b.snapshotsStatus : ""
        color: Cc.theme.accentRed
    }
    CcNote {
        visible: page.b && page.b.snapshotsResult !== ""
        text: page.b ? page.b.snapshotsResult : ""
        color: Cc.theme.accentGreen
    }
}

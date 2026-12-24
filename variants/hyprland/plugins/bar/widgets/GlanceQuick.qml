// Glance's quick panel: daemon state, enrollment, lock-screen wiring, last scan,
// and arm/disarm/test-scan actions.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/bar/quick"
import "GlanceLogic.js" as GlanceLogic
import "root:/i18n"

QuickPopup {
    id: q
    required property var bar
    property var backend

    readonly property var status: backend ? backend.status : null
    readonly property string stateLabel: GlanceLogic.stateLabel(status)
    readonly property var nextAction: backend && backend.binaryOk ? backend.nextAction : null

    property double nowMs: Date.now()

    Timer {
        interval: 1000
        running: q.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: q.nowMs = Date.now()
    }

    onVisibleChanged: {
        if (visible) {
            q.nowMs = Date.now()
            if (backend) backend.refresh()
        }
    }

    glyph: "\u{F0431}"
    // Actually set glyph via property after? QuickPopup glyph string.
    // We'll override by setting property in component:
    // (cannot have duplicate). Use title only.
    title: "Glance"
    sub: q.stateLabel
    settingsLabel: ""
    panelWidth: 380

    // Header count detail not in QuickPopup; add as sub maybe.
    // We'll append identities count to sub when armed.
    // Recompute sub:
    // (QuickPopup sub binding already; override below impossible). Instead set sub in onVisible? 
    // Use a property and binding via `sub` property assignment in component is fine; but we want dynamic.
    // We'll leave sub as stateLabel; details in body.

    function severityColor(severity) {
        if (severity === "good") return Quick.theme.accentGreen
        if (severity === "bad") return Quick.theme.accentRed
        return Quick.theme.textPrimary
    }

    function submitArm(passphrase, remember) {
        if (!q.backend || !q.backend.canArm || passphrase === "" || q.backend.actionBusy) return
        q.backend.arm(passphrase, remember)
    }

    // the passphrase ask: its own layer-shell panel beside the bar, because
    // a field in this popup never receives keys on niri (WifiPasswordPanel)
    typing: q.passPanel.visible
    property var passPanel: GlancePassPanel {
        anchorItem: q.anchorItem
        active: q.visible && q.backend && q.backend.canArm
        fieldEnabled: !(q.backend && q.backend.actionBusy)
        panelWidth: q.panelWidth
        onArmRequested: (passphrase, remember) => q.submitArm(passphrase, remember)
        onCancelled: q.dismissed()
    }

    // --- body ---
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 12

        // next action
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: q.nextAction !== null && !(q.backend && q.backend.binaryMissing) && (q.backend ? q.backend.fetchError === "" : true)

            Text {
                Layout.fillWidth: true
                text: Tr.maybe(q.nextAction ? q.nextAction.explain : "")
                color: Quick.theme.textPrimary
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 12
            }

            QuickWide {
                visible: q.nextAction !== null && q.nextAction.command !== null
                glyph: q.nextAction ? q.nextAction.icon : ""
                label: q.nextAction ? q.nextAction.label : ""
                onClicked: { if (q.backend) q.backend.runNextAction() }
            }

            Text {
                Layout.fillWidth: true
                visible: !(q.backend && q.backend.canArm)
                text: Tr.maybe(q.nextAction ? q.nextAction.hint : "")
                color: Quick.theme.textMuted
                wrapMode: Text.WrapAnywhere
                font.family: Quick.mono
                font.pixelSize: 10
            }

            Text {
                Layout.fillWidth: true
                visible: q.backend && q.backend.launchError !== ""
                text: Tr.maybe(q.backend ? q.backend.launchError : "")
                color: Quick.theme.accentRed
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 10
            }
        }

        // arming is asked on passPanel (above), beside this panel

        // identities
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: q.status && q.status.armed && q.status.identities.length > 0

            Text {
                text: Tr.maybe("Enrolled")
                color: Quick.theme.accentPrimary
                font.family: Quick.mono
                font.pixelSize: 12
                font.bold: true
            }
            Repeater {
                model: q.status ? q.status.identities : []
                delegate: Text {
                    required property var modelData
                    Layout.fillWidth: true
                    text: Tr.maybe(GlanceLogic.identityLine(modelData))
                    color: modelData.enabled === false ? Quick.theme.textMuted : Quick.theme.textPrimary
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    font.family: Quick.sans
                    font.pixelSize: 12
                }
            }
            Text {
                Layout.fillWidth: true
                text: {
                    if (!q.status) return ""
                    var parts = []
                    if (q.status.camera !== "") parts.push(q.status.camera)
                    parts.push(q.status.remembered ? "passphrase remembered" : "arm again after login")
                    return parts.join(" · ")
                }
                color: Quick.theme.textMuted
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                font.family: Quick.sans
                font.pixelSize: 10
            }
        }

        // lock screen
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: GlanceLogic.lockLabel(q.status) !== ""

            Text {
                text: Tr.maybe("Lock screen")
                color: Quick.theme.accentPrimary
                font.family: Quick.mono
                font.pixelSize: 12
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: Tr.maybe(GlanceLogic.lockLabel(q.status))
                color: q.status && q.status.pam && q.status.pam.wired === true ? Quick.theme.textPrimary : Quick.theme.textMuted
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 12
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: Tr.maybe(GlanceLogic.indicatorLabel(q.status))
                color: q.status && q.status.lock && q.status.lock.patched === true ? Quick.theme.textPrimary : Quick.theme.textMuted
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 12
            }

            Text {
                Layout.fillWidth: true
                visible: q.backend && q.backend.status && q.backend.status.pam && q.backend.status.pam.sudo === true
                text: Tr.maybe("sudo face auth enabled")
                color: Quick.theme.accentGreen
                font.family: Quick.sans
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            QuickWide {
                visible: q.backend && q.backend.binaryOk
                         && !(q.backend.status && q.backend.status.pam && q.backend.status.pam.sudo === true)
                glyph: "\u{F02EC}"
                label: "Enable sudo face auth"
                onClicked: {
                    if (q.backend && q.backend.binaryOk) {
                        const cmd = q.backend.binaryPath + " setup-pam --sudo; echo; read -p 'Press Enter to close...'"
                        Quickshell.execDetached(["/usr/bin/xdg-terminal-exec", "sh", "-c", cmd])
                    }
                }
            }
        }

        // last scan
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: q.status && q.status.lastScan !== null

            Text {
                text: Tr.maybe("Last scan")
                color: Quick.theme.accentPrimary
                font.family: Quick.mono
                font.pixelSize: 12
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                text: Tr.maybe(GlanceLogic.lastScanText(q.status, q.nowMs))
                color: q.severityColor(GlanceLogic.outcomeSeverity(q.status && q.status.lastScan ? q.status.lastScan.outcome : ""))
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: Tr.maybe(GlanceLogic.lastScanReason(q.status))
                color: Quick.theme.textMuted
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 10
            }
        }

        // action feedback
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: {
                if (!q.backend) return ""
                if (q.backend.actionName === "authenticate") return "Scanning — look at the camera..."
                if (q.backend.actionName !== "") return "Running " + q.backend.actionName + "..."
                if (q.backend.actionResult && q.backend.actionResult.error !== "") return q.backend.actionResult.error
                return ""
            }
            color: q.backend && q.backend.actionBusy ? Quick.theme.textPrimary : Quick.theme.accentRed
            wrapMode: Text.WordWrap
            font.family: Quick.sans
            font.pixelSize: 12
        }

        // binary missing
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            visible: q.backend && q.backend.binaryMissing

            Text {
                Layout.fillWidth: true
                text: Tr.maybe("glancectl is not usable")
                color: Quick.theme.accentRed
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Text {
                Layout.fillWidth: true
                visible: q.backend && q.backend.binaryProblem !== ""
                text: Tr.maybe(q.backend ? q.backend.binaryProblem : "")
                color: Quick.theme.textPrimary
                wrapMode: Text.WrapAnywhere
                font.family: Quick.mono
                font.pixelSize: 10
            }
            Text {
                Layout.fillWidth: true
                text: Tr.maybe("Install the glanced package, or set 'glancectl path' in settings.")
                color: Quick.theme.textMuted
                wrapMode: Text.WordWrap
                font.family: Quick.sans
                font.pixelSize: 10
            }

            QuickWide {
                Layout.fillWidth: true
                glyph: "\u{F0193}"
                label: "Install glanced"
                onClicked: {
                    // The lockfile sits beside this file: resolve it from here, not from a
                    // config-dir name or a checkout layout that may not match (both stale
                    // paths pointed at nothing, pip failed, and the terminal closed on the
                    // spot). Dependencies come from the lock, hash-pinned as ever, but
                    // glanced itself is then overlaid from the pinned fork commit below:
                    // upstream 0.4.0 plus libcamera capture, without which MIPI/IPU
                    // cameras open but never deliver a frame. --system-site-packages
                    // so the venv sees Arch's python-libcamera bindings. Hold the
                    // terminal open afterwards, like "Enable sudo face auth", so a
                    // failure is read instead of flashing past.
                    const lock = decodeURIComponent(Qt.resolvedUrl("glanced-0.4.0.lock").toString().replace("file://", ""));
                    const cmd = "python -m venv --system-site-packages ~/.local/share/glance && "
                        + "~/.local/share/glance/bin/pip install --require-hashes -r \"" + lock + "\" && "
                        + "~/.local/share/glance/bin/pip install --no-deps --force-reinstall \"glanced[runtime,gui] @ git+https://github.com/nightdevil00/glance-linux@bdc4bd4a04edc33d1dabda3a002f8154765a375e\" && "
                        + "~/.local/share/glance/bin/glancectl setup; "
                        + "echo; read -p 'Press Enter to close...'"
                    Quickshell.execDetached(["/usr/bin/xdg-terminal-exec", "sh", "-c", cmd])
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: q.backend && !q.backend.binaryMissing && q.backend.fetchError !== ""
            text: Tr.maybe(q.backend ? q.backend.fetchError : "")
            color: Quick.theme.accentRed
            wrapMode: Text.WordWrap
            font.family: Quick.sans
            font.pixelSize: 12
        }

        // footer
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                color: Quick.theme.textMuted
                font.family: Quick.sans
                font.pixelSize: 10
                text: {
                    if (!q.backend) return ""
                    if (q.backend.loading && q.backend.lastSuccessAt <= 0) return "Checking..."
                    if (q.backend.lastSuccessAt <= 0) return "Not checked yet"
                    return Tr.t("Updated %1", [GlanceLogic.elapsed(q.backend.lastSuccessAt, q.nowMs)])
                }
            }

            QuickWide {
                visible: q.backend && q.backend.status && q.backend.status.reachable && q.backend.status.armed
                glyph: "\u{F0146}" // no, use disarm icon
                // We'll just use text label via QuickWide? QuickWide uses glyph+label. Use label.
                label: "Disarm"
                onClicked: { if (q.backend) q.backend.disarm() }
            }
            QuickWide {
                glyph: "\u{F018D}"
                label: "Scan"
                enabled: q.backend ? q.backend.canScan : false
                onClicked: { if (q.backend && q.backend.canScan) q.backend.testScan() }
            }
            QuickWide {
                glyph: "\u{F018D}" // refresh icon? use sync
                label: "Refresh"
                onClicked: { if (q.backend) q.backend.refresh() }
            }
        }
    }
}

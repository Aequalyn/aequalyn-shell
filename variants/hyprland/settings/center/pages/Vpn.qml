// VPN: the ones you have, on or off, and adding one from the file its provider gives
// (WireGuard's .conf, OpenVPN's .ovpn). plugins/vpn/VpnService.qml does the work.
import QtQuick
import QtQuick.Layouts
import "root:/plugins/vpn"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "VPN"
    sub: VpnService.on ? Tr.t("On: %1. Your traffic goes through it.", [VpnService.names])
        : VpnService.vpns.length > 0 ? "Off: you are on the network directly."
        : "Send your traffic through a provider, your work or your home."
    actions: [
        CcButton {
            text: "Add from a file"
            icon: "\u{F0415}"
            primary: VpnService.vpns.length === 0 && !VpnService.chosen
            enabled: !VpnService.busy
            onClicked: { VpnService.choose(); Cc.close() }
        }
    ]
    Component.onCompleted: { VpnService.watched = true; VpnService.refresh() }
    Component.onDestruction: VpnService.watched = false
    readonly property var chosen: VpnService.chosen
    readonly property bool missing: !!chosen && !!chosen.need && !VpnService.openvpnReady
    property string forgetting: ""      // asked once more before it goes

    CcNote {
        visible: VpnService.message !== ""
        text: VpnService.message
        color: VpnService.failed ? Cc.theme.accentRed : Cc.theme.textSecondary
    }

    CcSection {
        visible: !!page.chosen
        title: "Add this VPN"
        hint: page.chosen ? page.chosen.file : ""
        CcField {
            id: nameField
            Layout.fillWidth: true
            placeholder: "Its name"
            text: page.chosen ? page.chosen.name : ""
        }
        CcField {
            id: userField
            visible: !!page.chosen && page.chosen.login
            Layout.fillWidth: true
            placeholder: "User name"
        }
        CcField {
            id: passField
            visible: !!page.chosen && page.chosen.login
            Layout.fillWidth: true
            placeholder: "Password"
            echoMode: TextInput.Password
            onAccepted: page.add()
        }
        CcNote {
            visible: !!page.chosen && (page.chosen.ignored || []).length > 0
            text: page.chosen ? Tr.t("The file also asks for commands to run or settings of its own tool (%1). They are left out.", [(page.chosen.ignored || []).join(", ")]) : ""
        }
        CcNote {
            visible: page.missing
            text: "This is an OpenVPN file, which needs one small package first. Install it, then add the VPN."
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcButton {
                visible: page.missing
                text: "Install OpenVPN support"
                primary: true
                onClicked: Cc.ipc(["store", "package", "arch", page.chosen.need], true)
            }
            CcButton {
                text: "Add"
                primary: !page.missing
                enabled: !page.missing && !VpnService.busy && (!page.chosen || !page.chosen.login || (userField.text !== "" && passField.text !== ""))
                onClicked: page.add()
            }
            CcButton { text: "Cancel"; onClicked: { passField.text = ""; VpnService.chosen = null } }
            Item { Layout.fillWidth: true }
        }
    }
    function add() {
        VpnService.add(nameField.text.trim(), userField.text, passField.text)
        passField.text = ""
    }

    CcSection {
        visible: VpnService.vpns.length > 0
        title: "Your VPNs"
        Repeater {
            model: VpnService.vpns
            delegate: CcRow {
                id: row
                required property var modelData
                readonly property bool asked: page.forgetting === modelData.uuid
                icon: "\u{F0582}"
                highlight: modelData.state === "on"
                translated: false
                title: modelData.name
                sub: (modelData.kind === "wireguard" ? "WireGuard" : modelData.kind === "openvpn" ? "OpenVPN" : modelData.kind) + "  ·  "
                    + Tr.t(modelData.state === "on" ? "On" : modelData.state === "starting" || busy ? "Connecting…" : "Off")
                busy: VpnService.busyUuid === modelData.uuid
                action: Tr.t(modelData.state === "off" ? "Turn on" : "Turn off")
                primary: modelData.state === "off"
                action2: Tr.t(asked ? "Really forget it?" : "Forget")
                danger2: true
                onActivated: VpnService.toggle(modelData)
                onActivated2: {
                    if (!asked) { page.forgetting = modelData.uuid; return }
                    page.forgetting = ""
                    VpnService.remove(modelData)
                }
                CcSwitch {
                    visible: row.modelData.kind === "wireguard"
                    checked: row.modelData.auto
                    onToggled: v => VpnService.setAuto(row.modelData, v)
                }
            }
        }
        CcNote {
            visible: VpnService.vpns.some(v => v.kind === "wireguard")
            text: "The switch turns a WireGuard VPN on by itself whenever you are online."
        }
    }
    CcSection {
        visible: VpnService.known && VpnService.vpns.length === 0 && !page.chosen
        title: "How to get one"
        CcNote { text: "On your provider's site, look for a WireGuard or OpenVPN configuration and download the file for Linux (.conf or .ovpn). A home router or your work can give you the same kind of file. Then press “Add from a file”." }
    }
}

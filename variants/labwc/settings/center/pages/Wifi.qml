// Wi-Fi: on or off, the networks around you, and the password for a new one.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/wifi"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Wi-Fi"
    sub: !WifiService.available ? "No Wi-Fi adapter was found."
        : !WifiService.wifiEnabled ? "Wi-Fi is off."
        : WifiService.connectedName !== "" ? Tr.t("Connected to %1.", [WifiService.connectedName])
        : "Not connected."
    actions: [
        CcButton {
            text: WifiService.scanning ? "Looking…" : "Look again"; icon: "\u{F0450}"
            enabled: WifiService.available && WifiService.wifiEnabled
            onClicked: page.scan()
        }
    ]

    // the network credentials are being typed for, and which form to show
    property string askingFor: ""
    property bool askingEnterprise: false
    property bool askingHidden: false
    // the enterprise sign-in's own settings; PEAP with MSCHAPv2 is what most eduroam networks use
    property bool eapMore: false
    property string eapMethod: "peap"
    property string eapPhase2: "mschapv2"
    // what the server's certificate is checked against: system | file | none
    property string eapCheck: "system"
    property bool eapLegacy: false
    readonly property bool eapFromFile: eapConfig.text.trim() !== ""
    // a certificate of your own instead of a password (a setup file may ask for one too)
    readonly property bool eapOwnCert: page.eapMore && (page.eapFromFile || page.eapMethod === "tls")
    readonly property var eapPhase2Options: eapMethod === "ttls"
        ? [{ key: "pap", label: "PAP" }, { key: "mschapv2", label: "MSCHAPv2" }, { key: "mschap", label: "MSCHAP" }, { key: "chap", label: "CHAP" }, { key: "gtc", label: "GTC" }]
        : [{ key: "mschapv2", label: "MSCHAPv2" }, { key: "gtc", label: "GTC" }]

    // the network whose details are open (click a row, not its Connect button)
    property string selectedSsid: ""
    readonly property var selectedNetwork: WifiService.networkForSsid(page.selectedSsid)
    readonly property bool selectedKnown: !!page.selectedNetwork && !!page.selectedNetwork.known
    readonly property bool selectedEnterprise: !!page.selectedNetwork
        && WifiService.isEnterprise(page.selectedNetwork.security)
    readonly property real speedScale: Math.max(100,
        Math.ceil(Math.max(WifiService.speedDownload, WifiService.speedUpload) / 100) * 100)

    function selectNetwork(net) {
        const ssid = net ? (net.name || "") : ""
        page.selectedSsid = page.selectedSsid === ssid ? "" : ssid
        WifiService.revealedPassword = ""
        WifiService.revealStatus = ""
        detailPassword.text = ""
        detailIdentity.text = ""
        detailCa.text = ""
    }
    function connectSelected() {
        const net = page.selectedNetwork
        if (!net) return
        if (net.connected) { WifiService.disconnectNetwork(net); return }
        if (page.selectedKnown) { WifiService.connectNetwork(net); return }
        if (WifiService.requiresCredentials(net.security)) {
            page.askingEnterprise = page.selectedEnterprise
            page.askingFor = page.selectedSsid
            return
        }
        WifiService.connectNetwork(net)
    }

    function scan() { WifiService.scan(); stopScan.restart(); }
    Component.onCompleted: { scan(); takeSignIn() }
    // the bar's Wi-Fi panel sends enterprise networks here
    function takeSignIn() {
        if (WifiService.signInFor === "") return
        page.askingHidden = false
        page.askingEnterprise = true
        page.askingFor = WifiService.signInFor
        WifiService.signInFor = ""
    }
    Connections {
        target: WifiService
        function onSignInForChanged() { page.takeSignIn() }
        // the form stays as it was typed until the network has let us in
        function onEapDone(ok) { if (ok && page.askingEnterprise) page.cancel() }
    }
    Timer { id: stopScan; interval: 3000; onTriggered: WifiService.setScanning(false) }
    Timer { interval: 5000; repeat: true; running: true; onTriggered: WifiService.scan() }

    function strength(n) {
        const s = n.signalStrength || 0;
        return s <= 1 ? s * 100 : s;
    }
    function glyph(n) {
        const s = strength(n);
        return s >= 75 ? "\u{F0928}" : s >= 50 ? "\u{F0925}" : s >= 25 ? "\u{F0922}" : "\u{F091F}";
    }

    CcToggle {
        title: "Wi-Fi"
        sub: "Turn it off to save battery, or on a plane."
        enabled: WifiService.available
        checked: WifiService.wifiEnabled
        onToggled: WifiService.toggleWifi()
    }

    CcToggle {
        setting: "wifiAllowRestricted"
        title: "Allow restricted networks"
        sub: "Open captive portal logins and join enterprise networks like eduroam."
        enabled: WifiService.available
    }

    CcSection {
        visible: WifiService.allowRestricted && (WifiService.portalDetected || WifiService.eapStatus !== "")
        title: "Network sign-in"
        hint: "Only used while this switch is on."
        CcNote {
            visible: WifiService.portalDetected
            text: "This network asks you to sign in a browser before it gives you internet access."
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcButton {
                visible: WifiService.portalDetected
                text: "Open login page"
                primary: true
                onClicked: WifiService.openCaptivePortal()
            }
            CcButton {
                visible: WifiService.portalDetected
                text: "I've signed in — check again"
                onClicked: WifiService.recheckConnectivity()
            }
        }
        CcNote {
            visible: WifiService.eapStatus !== ""
            text: WifiService.eapStatus
        }
    }

    // ---- the selected network: details, credentials, forget, speed test ----
    CcSection {
        visible: page.selectedSsid !== ""
        title: "Network details"
        hint: page.selectedSsid + "  ·  " + (page.selectedKnown ? "Saved on this machine" : "New network")
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: Tr.maybe(page.selectedSsid)
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 13
                font.weight: Font.DemiBold
                Layout.fillWidth: true
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            CcButton { text: "Close"; onClicked: page.selectedSsid = "" }
        }
        CcNote {
            text: (page.selectedNetwork ? WifiService.securityText(page.selectedNetwork.security) : "")
                + "  ·  " + Tr.t(page.selectedNetwork && page.strength(page.selectedNetwork) >= 66 ? "strong signal"
                : page.selectedNetwork && page.strength(page.selectedNetwork) >= 33 ? "good signal" : "weak signal")
                + (page.selectedNetwork && page.selectedNetwork.connected ? "  ·  " + Tr.t("connected") : "")
        }
        CcField {
            id: detailIdentity
            visible: page.selectedEnterprise
            Layout.fillWidth: true
            placeholder: "Username, e.g. user@example.edu"
        }
        CcField {
            id: detailPassword
            Layout.fillWidth: true
            placeholder: page.selectedKnown ? "Enter a new password to change it" : "Password"
            echoMode: TextInput.Password
        }
        CcField {
            id: detailCa
            visible: page.selectedEnterprise
            Layout.fillWidth: true
            placeholder: "CA certificate file (optional)"
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcButton {
                text: page.selectedNetwork && page.selectedNetwork.connected ? "Disconnect" : "Connect"
                primary: true
                onClicked: page.connectSelected()
            }
            CcButton {
                visible: page.selectedKnown
                text: "Apply details"
                enabled: detailPassword.text.length > 0
                onClicked: {
                    if (WifiService.updateCredentials(page.selectedSsid, detailIdentity.text,
                                                      detailPassword.text, detailCa.text))
                        detailPassword.text = ""
                }
            }
            CcButton {
                visible: page.selectedKnown
                text: "Reveal password"
                onClicked: WifiService.revealPassword(page.selectedSsid)
            }
            CcButton {
                visible: page.selectedKnown
                text: "Forget"
                danger: true
                onClicked: {
                    WifiService.forgetNetwork(page.selectedNetwork)
                    page.selectedSsid = ""
                }
            }
        }
        CcNote {
            visible: WifiService.revealStatus !== ""
            text: WifiService.revealStatus
        }
        CcNote {
            visible: WifiService.revealedPassword !== ""
            text: Tr.t("Saved password: %1", [WifiService.revealedPassword])
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            CcButton {
                text: WifiService.speedRunning ? "Stop test" : "Run speed test"
                primary: !WifiService.speedRunning
                onClicked: WifiService.speedRunning ? WifiService.stopSpeedTest() : WifiService.runSpeedTest()
            }
            Text {
                text: Tr.maybe(WifiService.speedPhase === "download" ? "Downloading…"
                    : WifiService.speedPhase === "upload" ? "Uploading…"
                    : WifiService.speedPhase === "done" ? "Done"
                    : WifiService.speedPhase.indexOf("error") === 0 ? WifiService.speedPhase : "")
                color: Cc.theme.textMuted
                font.family: Cc.sans
                font.pixelSize: 10
                Layout.fillWidth: true
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            SpeedGauge {
                label: "DOWNLOAD"
                value: WifiService.speedDownload
                maxValue: page.speedScale
                color: Cc.theme.accentCyan
            }
            SpeedGauge {
                label: "UPLOAD"
                value: WifiService.speedUpload
                maxValue: page.speedScale
                color: Cc.theme.accentGreen
            }
        }
        Text {
            text: Tr.maybe('Measured with <a href="https://fast.com">fast.com</a>')
            color: Cc.theme.textMuted
            font.family: Cc.sans
            font.pixelSize: 9
            textFormat: Text.RichText
            onLinkActivated: Quickshell.execDetached(["xdg-open", "https://fast.com"])
        }
    }

    // credentials for a network you haven't joined before: a PSK for the usual
    // case, or an identity/password/CA pair for enterprise networks (eduroam)
    Rectangle {
        visible: page.askingFor !== ""
        onVisibleChanged: if (visible) {
            if (page.askingEnterprise) eapIdentity.forceInput(); else password.forceActiveFocus()
        }
        Layout.fillWidth: true
        implicitHeight: askCol.implicitHeight + 32
        radius: 14
        color: Cc.theme.bgSurface
        border.width: 2
        border.color: Cc.theme.accentPrimary
        ColumnLayout {
            id: askCol
            x: 16; y: 16
            width: parent.width - 32
            spacing: 10
            Text {
                text: Tr.t(page.askingEnterprise ? "Sign in to “%1”" : "The password for “%1”", [page.askingFor])
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            CcNote {
                visible: page.askingEnterprise && WifiService.eapStatus !== ""
                text: WifiService.eapStatus
            }
            CcField {
                id: eapConfig
                visible: page.askingEnterprise
                Layout.fillWidth: true
                placeholder: "Your school's setup file (optional): the .eap-config from cat.eduroam.org fills in the rest"
            }
            CcField {
                id: eapIdentity
                visible: page.askingEnterprise
                Layout.fillWidth: true
                placeholder: "Username, e.g. user@example.edu"
                onAccepted: password.forceActiveFocus()
            }
            RowLayout {
                visible: page.askingEnterprise
                Layout.fillWidth: true
                spacing: 8
                CcSwitch { scale: 0.8; checked: page.eapMore; onToggled: v => page.eapMore = v }
                Text {
                    text: Tr.maybe("More settings: the method, an anonymous identity, the server's domain and certificates")
                    color: Cc.theme.textSecondary; font.family: Cc.sans; font.pixelSize: 12
                    wrapMode: Text.WordWrap; Layout.fillWidth: true
                }
            }
            CcSegments {
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile
                options: [{ key: "peap", label: "PEAP" }, { key: "ttls", label: "TTLS" }, { key: "tls", label: "TLS (certificate)" }, { key: "pwd", label: "PWD" }]
                current: page.eapMethod
                onChosen: key => {
                    page.eapMethod = key
                    if (!page.eapPhase2Options.some(o => o.key === page.eapPhase2)) page.eapPhase2 = page.eapPhase2Options[0].key
                }
            }
            CcSegments {
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile && (page.eapMethod === "peap" || page.eapMethod === "ttls")
                options: page.eapPhase2Options
                current: page.eapPhase2
                onChosen: key => page.eapPhase2 = key
            }
            CcField {
                id: eapAnon
                visible: page.askingEnterprise && page.eapMore && page.eapMethod !== "pwd"
                Layout.fillWidth: true
                placeholder: "Anonymous identity, e.g. anonymous@example.edu (if your network asks for one)"
            }
            Text {
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile
                text: Tr.maybe("How to check that the network is the real one")
                color: Cc.theme.textSecondary; font.family: Cc.sans; font.pixelSize: 12
                wrapMode: Text.WordWrap; Layout.fillWidth: true
            }
            CcSegments {
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile
                options: [{ key: "system", label: "System certificates" }, { key: "file", label: "A certificate file" }, { key: "none", label: "Don't check" }]
                current: page.eapCheck
                onChosen: key => page.eapCheck = key
            }
            CcNote {
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile && page.eapCheck === "none"
                text: "Not safe: someone who copies this network's name can read your password. Only for a network that gives out no certificate."
            }
            CcField {
                id: eapDomain
                visible: page.askingEnterprise && page.eapMore && page.eapCheck !== "none"
                Layout.fillWidth: true
                placeholder: "Server domain, e.g. example.edu (checks you reach the real network)"
            }
            CcField {
                id: eapCa
                visible: page.askingEnterprise && page.eapMore && !page.eapFromFile && page.eapCheck === "file"
                Layout.fillWidth: true
                placeholder: "CA certificate file, e.g. ~/Downloads/ca.pem"
            }
            RowLayout {
                visible: page.askingEnterprise && page.eapMore
                Layout.fillWidth: true
                spacing: 8
                CcSwitch { scale: 0.8; checked: page.eapLegacy; onToggled: v => page.eapLegacy = v }
                Text {
                    text: Tr.maybe("Allow old encryption (TLS 1.0 and 1.1), for a sign-in server that has nothing newer")
                    color: Cc.theme.textSecondary; font.family: Cc.sans; font.pixelSize: 12
                    wrapMode: Text.WordWrap; Layout.fillWidth: true
                }
            }
            CcField {
                id: eapClientCert
                visible: page.askingEnterprise && page.eapOwnCert
                Layout.fillWidth: true
                placeholder: "Your certificate file, e.g. /home/you/eduroam.pem"
            }
            CcField {
                id: eapKey
                visible: page.askingEnterprise && page.eapOwnCert
                Layout.fillWidth: true
                placeholder: "Your private key file"
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: 10
                color: Cc.theme.bgBase
                border.color: password.activeFocus ? Cc.theme.accentPrimary : Cc.theme.bgBorder
                border.width: 1
                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    color: Cc.theme.textPrimary
                    font.family: Cc.sans
                    font.pixelSize: 13
                    echoMode: show.checked ? TextInput.Normal : TextInput.Password
                    onAccepted: page.join()
                    Keys.onEscapePressed: event => { page.cancel(); event.accepted = true; }
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: password.text === ""
                        text: Tr.maybe("Password")
                        color: Cc.theme.textMuted; font.family: Cc.sans; font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                CcSwitch { id: show; scale: 0.8; onToggled: v => checked = v }
                Text {
                    text: Tr.maybe(page.askingEnterprise && page.eapMore && page.eapMethod === "tls" ? "Show the key's password (if it has one)" : "Show the password")
                    color: Cc.theme.textSecondary; font.family: Cc.sans; font.pixelSize: 12; Layout.fillWidth: true
                }
                CcButton { text: "Cancel"; onClicked: page.cancel() }
                CcButton {
                    text: page.askingEnterprise ? "Sign in" : "Join"
                    primary: true
                    enabled: page.askingEnterprise
                        ? (!WifiService.eapBusy && eapIdentity.text.length > 0
                           && ((page.eapOwnCert && eapClientCert.text.length > 0 && eapKey.text.length > 0)
                               || (password.text.length > 0 && (page.eapFromFile || !page.eapOwnCert))))
                        : password.text.length > 0
                    onClicked: page.join()
                }
            }
        }
    }
    function join() {
        const net = page.askingHidden ? { name: page.askingFor } : WifiService.networkForSsid(page.askingFor);
        if (net) {
            if (page.askingEnterprise) {
                const file = page.eapFromFile;
                const own = !page.eapMore ? {} : { anonymousIdentity: eapAnon.text, domain: eapDomain.text, legacyTls: page.eapLegacy,
                                                       clientCert: page.eapOwnCert ? eapClientCert.text : "", privateKey: page.eapOwnCert ? eapKey.text : "" };
                if (page.eapMore && !file) Object.assign(own, { eap: page.eapMethod, phase2: page.eapPhase2,
                    noServerCheck: page.eapCheck === "none" });
                WifiService.connectWithEap(net, eapIdentity.text, password.text,
                    page.eapMore && !file && page.eapCheck === "file" ? eapCa.text : "",
                    Object.assign(own, { eapConfig: eapConfig.text.trim(), hidden: page.askingHidden }));
                return;   // the form closes once the network has let us in
            } else
                WifiService.connectWithPsk(net, password.text);
        }
        cancel();
    }
    function cancel() {
        password.text = ""; eapIdentity.text = ""; eapCa.text = ""; eapConfig.text = "";
        page.eapCheck = "system"; page.eapLegacy = false; page.askingHidden = false;
        eapAnon.text = ""; eapDomain.text = ""; eapClientCert.text = ""; eapKey.text = "";
        page.eapMore = false; page.eapMethod = "peap"; page.eapPhase2 = "mschapv2";
        page.askingFor = ""; page.askingEnterprise = false;
    }

    // the saved network's own settings (WifiNetworkSettings.qml)
    WifiNetworkSettings {
        visible: page.selectedKnown
        ssid: page.selectedKnown ? page.selectedSsid : ""
    }

    CcSection {
        visible: WifiService.wifiEnabled
        title: "Networks around you"
        CcNote {
            visible: WifiService.networkCount === 0
            text: WifiService.scanning ? "Looking for networks…" : "No networks found. Look again in a moment."
        }
        Repeater {
            model: WifiService.networks
            delegate: CcRow {
                required property var modelData
                readonly property bool locked: WifiService.requiresCredentials(modelData.security)
                readonly property bool enterprise: WifiService.isEnterprise(modelData.security)
                icon: page.glyph(modelData)
                highlight: modelData.connected || (modelData.name || "") === page.selectedSsid
                clickable: true
                onClicked: page.selectNetwork(modelData)
                title: modelData.name || "Hidden network"
                sub: Tr.t(modelData.connected ? "Connected" : modelData.known ? "Joined before"
                      : enterprise ? "Needs a sign-in" : locked ? "Needs a password" : "Open")
                    + "  ·  " + Tr.t(page.strength(modelData) >= 66 ? "strong signal" : page.strength(modelData) >= 33 ? "good signal" : "weak signal")
                action: modelData.connected ? "Disconnect" : "Connect"
                primary: !modelData.connected
                action2: modelData.known ? "Forget" : ""
                danger2: true
                onActivated: {
                    if (modelData.connected) WifiService.disconnectNetwork(modelData);
                    else if (enterprise && !modelData.known) {
                        page.askingEnterprise = true;
                        page.askingFor = modelData.name || "";
                    } else if (locked && !modelData.known) page.askingFor = modelData.name || "";
                    else WifiService.connectNetwork(modelData);
                }
                onActivated2: WifiService.forgetNetwork(modelData)
            }
        }
    }

    WifiHidden {
        visible: WifiService.wifiEnabled
        onSignIn: ssid => { page.askingHidden = true; page.askingEnterprise = true; page.askingFor = ssid }
    }
}

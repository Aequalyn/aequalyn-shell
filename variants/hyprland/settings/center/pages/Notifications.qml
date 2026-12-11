// Notifications: where they pop up. Wherever that is, they keep clear of the bar and the
// docks on that edge (plugins/notifications/NotificationPopup.qml).
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Notifications"
    sub: "Where notifications pop up. They never cover the bar or a dock."

    CcSection {
        title: "Where they pop up"
        hint: "On every screen, beside the bar and the docks, never over them."
        CcSegments {
            options: [
                { key: "top-left", label: "Top left" }, { key: "top-center", label: "Top middle" },
                { key: "top-right", label: "Top right" }, { key: "middle-left", label: "Middle left" },
                { key: "middle-right", label: "Middle right" }, { key: "bottom-left", label: "Bottom left" },
                { key: "bottom-center", label: "Bottom middle" }, { key: "bottom-right", label: "Bottom right" }
            ]
            current: AequalynSettings.notificationPosition
            onChosen: key => AequalynSettings.apply("notificationPosition", key)
        }
    }

    CcRow {
        icon: "\u{F009A}"
        title: "Try it"
        sub: "Sends a notification, to see where it lands."
        action: "Send one"
        onActivated: Quickshell.execDetached(["notify-send", "-a", "Aequalyn", Tr.t("Notifications"), Tr.t("This is where they pop up.")])
    }
}

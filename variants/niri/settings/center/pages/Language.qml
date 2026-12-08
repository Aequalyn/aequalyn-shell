// Language: the language the desktop speaks (i18n/Tr.qml). "Auto" follows the system's
// own language, the one the installer set; apps follow the system's language themselves.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "root:/i18n"
import ".."

CcPage {
    id: page
    title: "Language"
    sub: "The language of the desktop: its bar, panels, menus and this Control Center."

    CcSection {
        title: "Desktop language"
        hint: "Auto speaks the system's language, the one picked when installing, or English when it is none of these."
        CcChoice {
            setting: "language"
            options: [{ key: "auto", label: "Auto" }].concat(Tr.languages.map(l => ({ key: l.code, label: l.name })))
        }
    }
    CcNote {
        text: Tr.t("The system's language is %1, so Auto speaks %2.",
                   [Quickshell.env("LANG") || "C", (Tr.languages.find(l => l.code === Tr.system) || { name: "English" }).name])
    }
    CcNote {
        text: "Apps (the browser, Files, the terminal) speak the system's language. A text with no translation yet shows in English."
    }
}

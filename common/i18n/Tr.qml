// The desktop's language. `Tr.t("Some text")` is that text in the language picked in
// Control Center → System → Language ("auto": the system's own LANG, set by the
// installer), or the English it was given when there is no translation for it. %1, %2 ...
// take `args` in order. Reading `Tr.lang` (as t() does) makes a binding follow a change
// of language at once.
//
// The translations are tables/*.tsv (English, then ro, nl, fr, es, one row per text);
// `python3 build.py` turns them into ro.js, nl.js, fr.js and es.js. Shared by every
// session: variants/<session>/i18n links here.
pragma Singleton
import QtQuick
import Quickshell
import "root:/settings"
import "Catalogs.js" as Catalogs

Singleton {
    id: tr
    readonly property var languages: Catalogs.languages
    readonly property string system: Catalogs.fromLocale(Quickshell.env("LANG") || Quickshell.env("LC_MESSAGES") || "")
    readonly property string setting: AequalynSettings.language || "auto"
    readonly property string lang: setting === "auto" || !Catalogs.has(setting) ? system : setting

    function t(text, args) { return Catalogs.tr(tr.lang, text, args); }
    // dates and times in the desktop's language: day and month names, AM/PM
    readonly property var locale: Qt.locale(({ en: "en_US", ro: "ro_RO", nl: "nl_NL", fr: "fr_FR", es: "es_ES" })[tr.lang] || "en_US")
    function date(d, format) { return (d instanceof Date ? d : new Date(d)).toLocaleString(tr.locale, format); }
    // a text already shown somewhere in English, or empty: translated when it can be
    function maybe(text) { return text ? Catalogs.tr(tr.lang, String(text)) : text; }
    // the text in each of the five languages: to size a box once for all of them
    function every(text) { return Catalogs.languages.map(l => Catalogs.tr(l.code, String(text || ""))); }
}

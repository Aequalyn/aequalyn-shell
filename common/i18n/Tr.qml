// The desktop's language. `Tr.t("Some text")` is that text in the language picked in
// Control Center → System → Language ("auto": the system's own LANG, set by the
// installer), or the English it was given when there is no translation for it. %1, %2 ...
// take `args` in order. Reading `Tr.catalog` (as t() does) makes a binding follow a change
// of language at once.
//
// The translations are tables/*.tsv (English, then ro, nl, fr, es, one row per text) and,
// for every later language, tables/<lang>/*.tsv (English and that language); `python3
// build.py` turns them into <lang>.js and Languages.js. Shared by every session:
// variants/<session>/i18n links here.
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

    // Only the language in use is in memory: eleven of them would take some 40 MB.
    readonly property var catalog: tr.load(tr.lang)
    function load(code) {
        if (code === "en") return null;
        const o = Qt.createQmlObject('import QtQml; import "' + code + '.js" as C; QtObject { property var strings: C.strings }',
                                     tr, Qt.resolvedUrl("catalog.qml"));
        const strings = o.strings;
        o.destroy();
        return strings;
    }

    function t(text, args) { return Catalogs.tr(tr.catalog, text, args); }
    // dates and times in the desktop's language: day and month names, AM/PM
    readonly property var locale: Qt.locale(Catalogs.localeOf(tr.lang))
    function date(d, format) { return (d instanceof Date ? d : new Date(d)).toLocaleString(tr.locale, format); }
    // a text already shown somewhere in English, or empty: translated when it can be
    function maybe(text) { return text ? Catalogs.tr(tr.catalog, String(text)) : text; }
    // A community plugin (the Store puts it in ~/.local/share/aequalyn/plugins) speaks the
    // languages its creator gave it, and only those: nothing of it is translated here.
    // ours(obj): obj was placed by Aequalyn's own code, not by a community plugin's file (the
    // file an object is declared in is the one its context resolves against). The shared
    // parts (CcButton, CcRow, KitPanel...) keep it in `translated` and show their texts
    // through maybeIf(translated, text), so the same part translates in a page of the
    // shell and leaves a community plugin's words as they are.
    readonly property string communityDir: "file://" + (Quickshell.env("HOME") || "") + "/.local/share/aequalyn/plugins/"
    function ours(obj) { return !obj || decodeURIComponent(String(Qt.resolvedUrl(".", obj))).indexOf(tr.communityDir) !== 0; }
    function maybeIf(on, text) { return on ? tr.maybe(text) : text; }
}

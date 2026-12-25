# Qml I18N — Aequalyn skill reference

## QML conventions

- `import "root:/…"` for cross-directory QML. Keep the surrounding style;
  comments concise.
- Control Center controls (`CcRow`, `CcSlider`, `CcToggle`, `CcChoice`,
  `CcField`, `CcButton`, `CcNote` in `settings/center/`) translate their own
  `title/sub/hint/text/label/placeholder`. **A `CcChoice` never goes inside a
  `CcRow`**: the row's height ignores trailing content and its title column
  takes all the width, so segments overflow and overlap following rows. Use a
  `RowLayout`: fixed-width label `Text` (180px, elide + HorizontalFit at 80%)
  + `CcChoice { Layout.fillWidth: true }` (see `pages/Bar.qml` quick panels).
  A `ColumnLayout` label in that slot also breaks allocation — keep it a
  single `Text`.
- Sliders save on release (`committed`), steppers commit immediately.
  `CcSlider` with `setting:` writes through `AequalynSettings.apply()`.
## Languages (i18n)

- Every visible string is English in source, translated via `Tr`
  (`import "root:/i18n"`, variant `i18n/` symlinks `common/i18n/`):
  `Tr.t("text", [args])` for new/formatted text (`%1`, never concatenation),
  `Tr.maybe(expr)` around existing bindings.
- Add the row (English + ro/nl/fr/es, tab-separated, same `%1`s) to
  `common/i18n/tables/*.tsv`, then run `python3 common/i18n/build.py`
  (regenerates the catalogs in `common/`). Every later language has its own
  `tables/<lang>/*.tsv` (English and that language): add the row there too.
  Check layout in French, German and Finnish (longest). Dates: `Tr.date(...)`, not `Qt.formatDateTime`.
- Single-line labels: `elide` + `fontSizeMode: Text.HorizontalFit` +
  `minimumPixelSize` 80%. Long titles wrap to two lines. Never a label in a
  `Row` without a width.
